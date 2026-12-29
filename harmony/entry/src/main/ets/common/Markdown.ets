/**
 * 轻量 Markdown 解析器（离线、纯 ArkTS，无第三方依赖）。
 * 覆盖预览常用语法：标题、段落、引用、有序/无序列表、代码块、分割线、图片、行内粗体/斜体/删除线/行内代码/链接。
 */

export interface MdInline {
  text: string;
  bold: boolean;
  italic: boolean;
  code: boolean;
  strike: boolean;
  link: string;
}

export interface MdBlock {
  type: string; // heading | paragraph | code | quote | list | hr | image
  level: number;
  text: string;
  lang: string;
  ordered: boolean;
  marker: string;
  items: MdInline[];
  lines: MdInline[][];
  imageUrl: string;
  imageAlt: string;
}

function isMarkdownExtension(ext: string): boolean {
  return ext === 'md' || ext === 'markdown' || ext === 'mdown' || ext === 'mkd';
}

export function isMarkdownFile(fileName: string): boolean {
  const clean = (fileName ?? '').trim();
  const query = clean.indexOf('?');
  const base = query >= 0 ? clean.substring(0, query) : clean;
  const slash = base.lastIndexOf('/');
  const name = slash >= 0 ? base.substring(slash + 1) : base;
  const dot = name.lastIndexOf('.');
  if (dot < 0 || dot >= name.length - 1) {
    return false;
  }
  return isMarkdownExtension(name.substring(dot + 1).toLowerCase());
}

function resolveRelative(baseUrl: string, target: string): string {
  if (target.length === 0) {
    return target;
  }
  if (target.startsWith('http://') || target.startsWith('https://') || target.startsWith('data:') ||
    target.startsWith('mailto:') || target.startsWith('//') || target.startsWith('#')) {
    return target;
  }
  try {
    if (target.startsWith('/')) {
      const schemeIdx = baseUrl.indexOf('://');
      if (schemeIdx >= 0) {
        const rest = baseUrl.substring(schemeIdx + 3);
        const slashIdx = rest.indexOf('/');
        const origin = slashIdx >= 0 ? baseUrl.substring(0, schemeIdx + 3 + slashIdx) : baseUrl;
        return origin + target;
      }
    }
    if (target.startsWith('./') || target.startsWith('../')) {
      const q = baseUrl.indexOf('?');
      const hash = baseUrl.indexOf('#');
      let cut = baseUrl.length;
      if (q >= 0 && q < cut) {
        cut = q;
      }
      if (hash >= 0 && hash < cut) {
        cut = hash;
      }
      const baseNoQuery = baseUrl.substring(0, cut);
      const lastSlash = baseNoQuery.lastIndexOf('/');
      const baseDir = lastSlash >= 0 ? baseNoQuery.substring(0, lastSlash + 1) : baseNoQuery;
      let relative = target;
      if (relative.startsWith('./')) {
        relative = relative.substring(2);
      }
      let dir = baseDir;
      while (relative.startsWith('../')) {
        relative = relative.substring(3);
        const schemeIdx = dir.indexOf('://');
        const rest = schemeIdx >= 0 ? dir.substring(schemeIdx + 3) : dir;
        const idx = rest.lastIndexOf('/', rest.length - 2);
        if (idx >= 0) {
          dir = dir.substring(0, (schemeIdx >= 0 ? schemeIdx + 3 : 0) + idx + 1);
        }
      }
      return dir + relative;
    }
    if (baseUrl.indexOf('://') >= 0) {
      const lastSlash = baseUrl.lastIndexOf('/');
      if (lastSlash >= 0) {
        return baseUrl.substring(0, lastSlash + 1) + target;
      }
    }
    return target;
  } catch (err) {
    return target;
  }
}

/** 将 Markdown 内的相对链接/图片路径基于文本文件直链补全为绝对地址。 */
export function absolutizeMarkdownLinks(markdown: string, baseUrl: string): string {
  if (baseUrl.length === 0) {
    return markdown;
  }
  return markdown.replace(/\]\(\s*([^)\s]+)/g, (match: string, target: string) => {
    const resolved = resolveRelative(baseUrl, target);
    return resolved === target ? match : `](${resolved}`;
  });
}

function createInline(text: string, bold: boolean, italic: boolean, code: boolean, strike: boolean, link: string): MdInline {
  return { text: text, bold: bold, italic: italic, code: code, strike: strike, link: link };
}

/** 解析行内语法为样式片段。 */
export function parseInline(input: string): MdInline[] {
  const out: MdInline[] = [];
  const text = input ?? '';
  let i = 0;
  let plain = '';

  const flush = (): void => {
    if (plain.length > 0) {
      out.push(createInline(plain, false, false, false, false, ''));
      plain = '';
    }
  };

  while (i < text.length) {
    const ch = text.charAt(i);
    // 行内代码
    if (ch === '`') {
      let ticks = 1;
      while (i + ticks < text.length && text.charAt(i + ticks) === '`') {
        ticks++;
      }
      const marker = '`'.repeat(ticks);
      const end = text.indexOf(marker, i + ticks);
      if (end > i + ticks) {
        flush();
        out.push(createInline(text.substring(i + ticks, end), false, false, true, false, ''));
        i = end + ticks;
        continue;
      }
    }
    // 图片在行内降级为 [alt] 文本链接
    if (ch === '!' && i + 1 < text.length && text.charAt(i + 1) === '[') {
      const close = text.indexOf(']', i + 2);
      if (close > i + 2 && close + 1 < text.length && text.charAt(close + 1) === '(') {
        const endParen = text.indexOf(')', close + 2);
        if (endParen > close + 2) {
          flush();
          const alt = text.substring(i + 2, close);
          out.push(createInline(alt.length > 0 ? alt : '图片', false, true, false, false, ''));
          i = endParen + 1;
          continue;
        }
      }
    }
    // 链接 [text](url)
    if (ch === '[') {
      const close = text.indexOf(']', i + 1);
      if (close > i + 1 && close + 1 < text.length && text.charAt(close + 1) === '(') {
        const endParen = text.indexOf(')', close + 2);
        if (endParen > close + 2) {
          flush();
          const label = text.substring(i + 1, close);
          const href = text.substring(close + 2, endParen).trim();
          out.push(createInline(label.length > 0 ? label : href, false, false, false, false, href));
          i = endParen + 1;
          continue;
        }
      }
    }
    // 自动链接 <https://...>
    if (ch === '<') {
      const end = text.indexOf('>', i + 1);
      if (end > i + 1) {
        const inner = text.substring(i + 1, end);
        if (inner.startsWith('http://') || inner.startsWith('https://')) {
          flush();
          out.push(createInline(inner, false, false, false, false, inner));
          i = end + 1;
          continue;
        }
      }
    }
    // 粗体 / 删除线
    if (ch === '*' && text.substring(i, i + 2) === '**') {
      const end = text.indexOf('**', i + 2);
      if (end > i + 2) {
        flush();
        const inner = parseInline(text.substring(i + 2, end));
        for (const seg of inner) {
          out.push(createInline(seg.text, true, seg.italic, seg.code, seg.strike, seg.link));
        }
        i = end + 2;
        continue;
      }
    }
    if (ch === '~' && text.substring(i, i + 2) === '~~') {
      const end = text.indexOf('~~', i + 2);
      if (end > i + 2) {
        flush();
        const inner = parseInline(text.substring(i + 2, end));
        for (const seg of inner) {
          out.push(createInline(seg.text, seg.bold, seg.italic, seg.code, true, seg.link));
        }
        i = end + 2;
        continue;
      }
    }
    // 斜体
    if (ch === '*' || ch === '_') {
      const nextIsSame = i + 1 < text.length && text.charAt(i + 1) === ch;
      if (!nextIsSame) {
        const end = text.indexOf(ch, i + 1);
        if (end > i + 1 && end + 1 < text.length && text.charAt(end + 1) !== ch) {
          // 下划线在单词内不当作斜体
          const prevChar = i > 0 ? text.charAt(i - 1) : ' ';
          const prevWord = /[A-Za-z0-9]/.test(prevChar);
          const nextChar = i + 1 < text.length ? text.charAt(i + 1) : ' ';
          if (!(ch === '_' && prevWord && /[A-Za-z0-9]/.test(nextChar))) {
            flush();
            const inner = parseInline(text.substring(i + 1, end));
            for (const seg of inner) {
              out.push(createInline(seg.text, seg.bold, true, seg.code, seg.strike, seg.link));
            }
            i = end + 1;
            continue;
          }
        }
      }
    }
    // 转义字符
    if (ch === '\\' && i + 1 < text.length) {
      plain += text.charAt(i + 1);
      i += 2;
      continue;
    }
    plain += ch;
    i++;
  }
  flush();
  return out;
}

function emptyBlock(type: string): MdBlock {
  return {
    type: type, level: 0, text: '', lang: '', ordered: false, marker: '',
    items: [], lines: [], imageUrl: '', imageAlt: ''
  };
}

function isHr(line: string): boolean {
  const compact = line.replace(/\s/g, '');
  return compact.length >= 3 && (/^-+$/.test(compact) || /^\*+$/.test(compact) || /^_+$/.test(compact));
}

/** 解析块级 Markdown。 */
export function parseMarkdown(markdown: string): MdBlock[] {
  const blocks: MdBlock[] = [];
  const lines = (markdown ?? '').replace(/\r\n/g, '\n').replace(/\r/g, '\n').split('\n');
  let i = 0;
  let paragraph: string[] = [];

  const flushParagraph = (): void => {
    if (paragraph.length > 0) {
      const block = emptyBlock('paragraph');
      block.items = parseInline(paragraph.join(' ').trim());
      blocks.push(block);
      paragraph = [];
    }
  };

  while (i < lines.length) {
    const raw = lines[i];
    const line = raw.replace(/\t/g, '    ');
    const trimmed = line.trim();

    if (trimmed.length === 0) {
      flushParagraph();
      i++;
      continue;
    }

    // 围栏代码块
    const fence = trimmed.match(/^(```+|~~~+)\s*([A-Za-z0-9_+#.-]*)\s*$/);
    if (fence) {
      flushParagraph();
      const marker = fence[1];
      const block = emptyBlock('code');
      block.lang = fence[2] ?? '';
      const codeLines: string[] = [];
      i++;
      while (i < lines.length) {
        const codeLine = lines[i];
        if (codeLine.trim().startsWith(marker)) {
          i++;
          break;
        }
        codeLines.push(codeLine);
        i++;
      }
      block.text = codeLines.join('\n');
      blocks.push(block);
      continue;
    }

    // ATX 标题
    const heading = trimmed.match(/^(#{1,6})\s+(.*?)\s*#*$/);
    if (heading) {
      flushParagraph();
      const block = emptyBlock('heading');
      block.level = heading[1].length;
      block.items = parseInline(heading[2]);
      blocks.push(block);
      i++;
      continue;
    }

    // Setext 标题
    if (i + 1 < lines.length && paragraph.length === 0) {
      const underline = lines[i + 1].trim();
      if (/^=+$/.test(underline) || /^-{2,}$/.test(underline)) {
        const block = emptyBlock('heading');
        block.level = underline.startsWith('=') ? 1 : 2;
        block.items = parseInline(trimmed);
        blocks.push(block);
        i += 2;
        continue;
      }
    }

    // 分割线
    if (isHr(trimmed)) {
      flushParagraph();
      blocks.push(emptyBlock('hr'));
      i++;
      continue;
    }

    // 引用
    if (trimmed.startsWith('>')) {
      flushParagraph();
      const quoteLines: string[] = [];
      while (i < lines.length) {
        const q = lines[i].trim();
        if (!q.startsWith('>')) {
          break;
        }
        quoteLines.push(q.substring(1).trim());
        i++;
      }
      const block = emptyBlock('quote');
      block.lines = quoteLines.map((item: string) => parseInline(item));
      blocks.push(block);
      continue;
    }

    // 单独成行的图片 ![alt](url)
    const imageLine = trimmed.match(/^!\[([^\]]*)\]\(\s*([^)\s]+)(?:\s+"[^"]*")?\s*\)$/);
    if (imageLine) {
      flushParagraph();
      const block = emptyBlock('image');
      block.imageAlt = imageLine[1];
      block.imageUrl = imageLine[2];
      blocks.push(block);
      i++;
      continue;
    }

    // 列表
    const listMatch = line.match(/^(\s*)([-*+]|\d+[.)])\s+(.*)$/);
    if (listMatch) {
      flushParagraph();
      const ordered = /^\d/.test(listMatch[2]);
      const baseIndent = listMatch[1].length;
      const block = emptyBlock('list');
      block.ordered = ordered;
      const items: MdInline[][] = [];
      const markers: string[] = [];
      let index = 0;
      while (i < lines.length) {
        const current = lines[i].replace(/\t/g, '    ');
        const m = current.match(/^(\s*)([-*+]|\d+[.)])\s+(.*)$/);
        if (!m) {
          // 列表项的续行（缩进）
          const leading = current.match(/^\s+/);
          const indent = leading ? leading[0].length : 0;
          if (current.trim().length > 0 && indent > baseIndent && items.length > 0) {
            const last = items[items.length - 1];
            const cont = parseInline(current.trim());
            for (const seg of cont) {
              last.push(seg);
            }
            i++;
            continue;
          }
          break;
        }
        if (m[1].length > baseIndent && items.length > 0) {
          break;
        }
        if (m[1].length < baseIndent) {
          break;
        }
        index++;
        const markerText = ordered ? `${index}.` : '•';
        markers.push(markerText);
        const row = parseInline(m[3]);
        items.push(row);
        i++;
      }
      block.lines = items;
      block.marker = markers.join('|');
      blocks.push(block);
      continue;
    }

    // 表格：识别表头分隔行，简单渲染为若干行文本
    if (trimmed.indexOf('|') >= 0 && i + 1 < lines.length && /^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)+\|?\s*$/.test(lines[i + 1])) {
      flushParagraph();
      const rows: MdInline[][] = [];
      rows.push(parseInline(trimmed.replace(/^\|/, '').replace(/\|$/, '').replace(/\|/g, ' | ')));
      i += 2;
      while (i < lines.length && lines[i].trim().indexOf('|') >= 0) {
        rows.push(parseInline(lines[i].trim().replace(/^\|/, '').replace(/\|$/, '').replace(/\|/g, ' | ')));
        i++;
      }
      const block = emptyBlock('quote');
      block.lines = rows;
      blocks.push(block);
      continue;
    }

    paragraph.push(trimmed);
    i++;
  }
  flushParagraph();
  return blocks;
}
