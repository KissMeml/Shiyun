import Foundation
import UIKit

struct DownloadRecord: Codable, Identifiable {
    enum State: String, Codable {
        case queued, running, paused, completed, failed
    }

    var id = UUID()
    var name: String
    var platform: String
    var directURL: String
    var headers: [String: String]?
    var destinationName: String?
    var state: State = .queued
    var receivedBytes: Int64 = 0
    var totalBytes: Int64 = 0
    var error: String?
    var createdAt = Date()
    var taskIdentifier: Int?

    var progress: Double {
        guard totalBytes > 0 else { return state == .completed ? 1 : 0 }
        return min(1, max(0, Double(receivedBytes) / Double(totalBytes)))
    }
}

/// URLSession based downloader for the SwiftUI client.
/// The Go resolver supplies direct URLs and required headers; iOS handles the
/// actual transfers with background URLSession support.
final class DownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static var backgroundCompletionHandler: (() -> Void)?

    @Published var records: [DownloadRecord] = []

    private var session: URLSession!
    private var tasks: [Int: URLSessionDownloadTask] = [:]
    private let fileManager = FileManager.default

    var downloadsDirectory: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = documents.appendingPathComponent("Downloads", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var stateURL: URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = support.appendingPathComponent("Shiyun", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("downloads.json")
    }

    override init() {
        super.init()
        load()
        let config = URLSessionConfiguration.background(withIdentifier: "com.shiyun.app.downloads")
        config.sessionSendsLaunchEvents = true
        config.isDiscretionary = false
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 7 * 24 * 3600
        session = URLSession(configuration: config, delegate: self, delegateQueue: OperationQueue.main)
        reconnect()
    }

    func localURL(for record: DownloadRecord) -> URL? {
        let name = record.destinationName ?? record.name
        let url = downloadsDirectory.appendingPathComponent(name)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    @discardableResult
    func enqueue(name: String, platform: String, directURL: String, headers: [String: String]?) -> UUID? {
        guard let url = URL(string: directURL), !directURL.isEmpty else { return nil }
        let safe = uniqueFileName(sanitize(name))
        var record = DownloadRecord(name: safe, platform: platform, directURL: url.absoluteString, headers: headers)
        record.state = .queued
        records.insert(record, at: 0)
        persist()
        startTask(id: record.id)
        return record.id
    }

    func pause(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        if let task = tasks[records[index].taskIdentifier ?? -1] {
            task.suspend()
            records[index].state = .paused
            persist()
        }
    }

    func resume(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        let record = records[index]
        if record.state == .completed { return }
        if record.state == .paused, let task = tasks[record.taskIdentifier ?? -1] {
            task.resume()
            records[index].state = .running
            persist()
            return
        }
        if record.state == .failed || record.state == .queued || record.state == .paused {
            records[index].state = .queued
            records[index].error = nil
            records[index].receivedBytes = 0
            records[index].totalBytes = 0
            persist()
            startTask(id: id)
        }
    }

    func retry(_ id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }) else { return }
        if let task = tasks[records[index].taskIdentifier ?? -1] {
            task.cancel()
            tasks.removeValue(forKey: records[index].taskIdentifier ?? -1)
        }
        records[index].state = .queued
        records[index].error = nil
        records[index].receivedBytes = 0
        records[index].totalBytes = 0
        records[index].taskIdentifier = nil
        persist()
        startTask(id: id)
    }

    func remove(_ id: UUID) {
        if let index = records.firstIndex(where: { $0.id == id }) {
            if let task = tasks[records[index].taskIdentifier ?? -1] {
                task.cancel()
                tasks.removeValue(forKey: records[index].taskIdentifier ?? -1)
            }
            records.remove(at: index)
            persist()
        }
    }

    // MARK: - Private

    private func startTask(id: UUID) {
        guard let index = records.firstIndex(where: { $0.id == id }),
              let url = URL(string: records[index].directURL) else { return }
        var request = URLRequest(url: url)
        records[index].headers?.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        if request.value(forHTTPHeaderField: "User-Agent") == nil {
            request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        }
        let task = session.downloadTask(with: request)
        task.taskDescription = id.uuidString
        tasks[task.taskIdentifier] = task
        records[index].taskIdentifier = task.taskIdentifier
        records[index].state = .running
        persist()
        task.resume()
    }

    private func reconnect() {
        session.getAllTasks { [weak self] active in
            DispatchQueue.main.async {
                guard let self else { return }
                var alive = Set<Int>()
                for task in active {
                    alive.insert(task.taskIdentifier)
                    if let desc = task.taskDescription, let uuid = UUID(uuidString: desc),
                       let index = self.records.firstIndex(where: { $0.id == uuid }),
                       let downloadTask = task as? URLSessionDownloadTask {
                        self.tasks[task.taskIdentifier] = downloadTask
                        self.records[index].taskIdentifier = task.taskIdentifier
                        self.records[index].state = .running
                    }
                }
                for index in self.records.indices where self.records[index].state == .running || self.records[index].state == .queued {
                    if let tid = self.records[index].taskIdentifier, alive.contains(tid) { continue }
                    self.records[index].state = .failed
                    self.records[index].error = L10n.t("应用重启后任务中断，可点击重试", "Interrupted after app restart; tap Retry")
                }
                self.persist()
            }
        }
    }

    private func index(for task: URLSessionTask) -> Int? {
        if let desc = task.taskDescription, let uuid = UUID(uuidString: desc) {
            return records.firstIndex { $0.id == uuid }
        }
        return records.firstIndex { $0.taskIdentifier == task.taskIdentifier }
    }

    private func sanitize(_ name: String) -> String {
        let base = URL(fileURLWithPath: name).lastPathComponent
        let invalid = CharacterSet(charactersIn: "/\\:*?\"<>|\0")
        let cleaned = base.components(separatedBy: invalid).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "download" : String(cleaned.prefix(180))
    }

    private func uniqueFileName(_ name: String) -> String {
        let url = URL(fileURLWithPath: name)
        let ext = url.pathExtension
        let stem = ext.isEmpty ? name : url.deletingPathExtension().lastPathComponent
        var candidate = name
        var counter = 1
        while fileManager.fileExists(atPath: downloadsDirectory.appendingPathComponent(candidate).path) {
            candidate = ext.isEmpty ? "\(stem) (\(counter))" : "\(stem) (\(counter)).\(ext)"
            counter += 1
        }
        return candidate
    }

    private func persist() {
        let snapshot = records
        let url = stateURL
        DispatchQueue.global(qos: .utility).async {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let list = try? JSONDecoder().decode([DownloadRecord].self, from: data) else { return }
        records = list
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let index = index(for: downloadTask) else { return }
        records[index].receivedBytes = totalBytesWritten
        if totalBytesExpectedToWrite > 0 {
            records[index].totalBytes = totalBytesExpectedToWrite
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let index = index(for: downloadTask) else { return }
        if let http = downloadTask.response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            records[index].state = .failed
            records[index].error = "HTTP \(http.statusCode)"
            persist()
            return
        }
        let name = uniqueFileName(records[index].destinationName ?? records[index].name)
        let destination = downloadsDirectory.appendingPathComponent(name)
        do {
            if fileManager.fileExists(atPath: destination.path) {
                try fileManager.removeItem(at: destination)
            }
            try fileManager.moveItem(at: location, to: destination)
            records[index].destinationName = name
            records[index].state = .completed
            records[index].receivedBytes = records[index].totalBytes > 0 ? records[index].totalBytes : records[index].receivedBytes
            if records[index].totalBytes == 0 { records[index].totalBytes = records[index].receivedBytes }
            records[index].error = nil
        } catch {
            records[index].state = .failed
            records[index].error = error.localizedDescription
        }
        persist()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let index = index(for: task) else { return }
        if let error {
            let nsError = error as NSError
            if records[index].state == .paused && nsError.code == NSURLErrorCancelled {
                return
            }
            if records[index].state == .completed { return }
            records[index].state = .failed
            records[index].error = error.localizedDescription
            persist()
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            DownloadManager.backgroundCompletionHandler?()
            DownloadManager.backgroundCompletionHandler = nil
        }
    }
}
