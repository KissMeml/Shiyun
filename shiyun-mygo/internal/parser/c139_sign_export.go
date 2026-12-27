package parser

// C139SignHeaderPublic exposes the 139 request signer to the Harmony bridge.
func C139SignHeaderPublic(bodyJSON string) string { return c139SignHeader(bodyJSON) }
