# Changelog

## [0.22.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.21.0...v0.22.0) (2026-12-31)


### Bug Fixes

* **deps:** ezhttp 0.62.0, which spends less on each reply ([#73](https://github.com/Emerging-Patterns/ezmcp/issues/73)) ([8631671](https://github.com/Emerging-Patterns/ezmcp/commit/863167127f3e2750a5ea486fc98b7432e76878c0))

## [0.21.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.20.0...v0.21.0) (2026-12-31)


### Bug Fixes

* **deps:** ezjson 1.15.0, which prints a value nested however deep ([#71](https://github.com/Emerging-Patterns/ezmcp/issues/71)) ([6f436bd](https://github.com/Emerging-Patterns/ezmcp/commit/6f436bda5e5bb59ac38558f2749970bcf57937c2))

## [0.20.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.19.0...v0.20.0) (2026-12-31)


### Bug Fixes

* **deps:** the lock file has ezhttp 0.61.0's own hash ([#69](https://github.com/Emerging-Patterns/ezmcp/issues/69)) ([0cca1d0](https://github.com/Emerging-Patterns/ezmcp/commit/0cca1d0d64ccc6aeb81c01fa6ec6dabd7c2a2e2f))

## [0.19.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.18.0...v0.19.0) (2026-12-31)


### Bug Fixes

* **deps:** ezhttp 0.61.0, which reads a request's headers in one pass ([#67](https://github.com/Emerging-Patterns/ezmcp/issues/67)) ([7f85a54](https://github.com/Emerging-Patterns/ezmcp/commit/7f85a54c3062b9298cc86bc6c089917f139cc455))

## [0.18.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.17.0...v0.18.0) (2026-12-31)


### Bug Fixes

* **deps:** ezhttp 0.60.0, where many requests at once don't hold a core ([#64](https://github.com/Emerging-Patterns/ezmcp/issues/64)) ([2833123](https://github.com/Emerging-Patterns/ezmcp/commit/2833123e3ca64175326981dfb735811b8b8be533))

## [0.17.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.16.0...v0.17.0) (2026-12-31)


### Features

* a server of an OpenAPI document and the run of its tool calls ([#61](https://github.com/Emerging-Patterns/ezmcp/issues/61)) ([a424083](https://github.com/Emerging-Patterns/ezmcp/commit/a4240833956627adde01341f383901f48ff0601e))


### Bug Fixes

* an OpenAPI integer is told to the model as integer ([#63](https://github.com/Emerging-Patterns/ezmcp/issues/63)) ([6b38a70](https://github.com/Emerging-Patterns/ezmcp/commit/6b38a702fc224a5f4e172466c662622272ad6577))

## [0.16.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.15.0...v0.16.0) (2026-12-30)


### Bug Fixes

* **deps:** ezjson 1.10.0 and ezhttp 0.39.0 ([#58](https://github.com/Emerging-Patterns/ezmcp/issues/58)) ([87ab773](https://github.com/Emerging-Patterns/ezmcp/commit/87ab7734606c88d9b783a41ab1a71d346c4f0dc5))

## [0.15.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.14.0...v0.15.0) (2026-12-29)


### Bug Fixes

* **deps:** ezjson 1.8.0 ([#55](https://github.com/Emerging-Patterns/ezmcp/issues/55)) ([ef13bfc](https://github.com/Emerging-Patterns/ezmcp/commit/ef13bfcd951842b309343046fffff9ea78295efa))

## [0.14.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.13.0...v0.14.0) (2026-12-29)


### Bug Fixes

* **deps:** ezjson 1.7.0 and ezhttp 0.36.0 ([#51](https://github.com/Emerging-Patterns/ezmcp/issues/51)) ([bd2cf1d](https://github.com/Emerging-Patterns/ezmcp/commit/bd2cf1d66eb603d2db08078e0e083725f5e88444))

## [0.13.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.12.0...v0.13.0) (2026-12-29)


### Bug Fixes

* **deps:** ezjson 1.6.0 and ezhttp 0.35.0 ([#49](https://github.com/Emerging-Patterns/ezmcp/issues/49)) ([a6b41bd](https://github.com/Emerging-Patterns/ezmcp/commit/a6b41bdda869a38bdd383d81c8b8bafd0324d40d))

## [0.12.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.11.0...v0.12.0) (2026-12-29)


### ⚠ BREAKING CHANGES

* a tool made of an operation that declares an `Authorization` header parameter no longer takes it as an argument. Add the field to the headers of `openapi.call`'s `Send` before sending it, as for any other credentials.

### Bug Fixes

* a long stdio message costs its length, not its square ([703ea38](https://github.com/Emerging-Patterns/ezmcp/commit/703ea3839d35085248dcf1c8d7ee67291cca0a79))
* an error response with no id is not answered with an error ([0553e77](https://github.com/Emerging-Patterns/ezmcp/commit/0553e771e1b4561d0bdea769289ced8b234b009b))
* an OpenAPI header parameter named Accept or Content-Type is ignored ([ad2935f](https://github.com/Emerging-Patterns/ezmcp/commit/ad2935f953fdcb3c630fa86d18a589c5cc99ce6d))
* an OpenAPI parameter behind an encoded or indexed `$ref` is not lost ([75a319e](https://github.com/Emerging-Patterns/ezmcp/commit/75a319ef38a6cc691b6548d1064b7ae2c727393c))
* **deps:** ezhttp 0.34.0, so one bad request no longer ends a server ([ba7bf04](https://github.com/Emerging-Patterns/ezmcp/commit/ba7bf0403cb242731eefc3033251a309daa1d36f))
* every schema in an OpenAPI input schema is JSON Schema ([cf94267](https://github.com/Emerging-Patterns/ezmcp/commit/cf94267f0775238a69ecacc53a13b0341318db3f))
* the client finds its reply anywhere in an event stream ([2093e92](https://github.com/Emerging-Patterns/ezmcp/commit/2093e92aae341ec80f8652a646a610dd7b98bf90))

## [0.11.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.10.0...v0.11.0) (2026-12-29)


### Bug Fixes

* `result.json` of an array no longer breaks the client's call ([4c91dab](https://github.com/Emerging-Patterns/ezmcp/commit/4c91dab02fcd5493f0b4598fcf0717f46da7a948))
* a path argument of `..` or "" no longer calls another operation ([bcb20b9](https://github.com/Emerging-Patterns/ezmcp/commit/bcb20b99ca580e9a80f719c11e2854a288fdde17))
* a stdio server run without a build answers before it waits ([fd230fc](https://github.com/Emerging-Patterns/ezmcp/commit/fd230fcd24379a908250ec66b11c7eeeeeddfb3e))
* an OpenAPI body with no schema no longer hides every tool ([ae3f078](https://github.com/Emerging-Patterns/ezmcp/commit/ae3f078bbe0e271f66d1f0aeb885ed51dd61610a))
* two operations of an OpenAPI document no longer share a tool name ([b6ea61c](https://github.com/Emerging-Patterns/ezmcp/commit/b6ea61c9379d780e516707b9d6b640907b046858))

## [0.10.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.9.0...v0.10.0) (2026-12-28)


### Bug Fixes

* **deps:** ezhttp 0.33.0, so a program on it can use ezmcp ([#43](https://github.com/Emerging-Patterns/ezmcp/issues/43)) ([7fdc4c8](https://github.com/Emerging-Patterns/ezmcp/commit/7fdc4c8ebbc390962aa6da39acd0eef8ac08741c))

## [0.9.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.8.0...v0.9.0) (2026-12-28)


### Bug Fixes

* a program can hold two versions of ezmcp ([#41](https://github.com/Emerging-Patterns/ezmcp/issues/41)) ([1cd8acd](https://github.com/Emerging-Patterns/ezmcp/commit/1cd8acdbc5c3836d29bf46f98dbd1455b1fc9011))

## [0.8.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.7.0...v0.8.0) (2026-12-28)


### Features

* **deps:** ezhttp 0.32.0, so a client reaches servers by IPv6 address ([#38](https://github.com/Emerging-Patterns/ezmcp/issues/38)) ([f934caf](https://github.com/Emerging-Patterns/ezmcp/commit/f934caf1c1b84ec8c925d093f8c835b86d760ee6))

## [0.7.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.6.0...v0.7.0) (2026-12-28)


### Bug Fixes

* **deps:** ezhttp 0.30.0, so a server cannot add a request to the client's ([#36](https://github.com/Emerging-Patterns/ezmcp/issues/36)) ([d9aad1c](https://github.com/Emerging-Patterns/ezmcp/commit/d9aad1c73e1724198b59f12e34188ee1a0bdff47))

## [0.6.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.5.0...v0.6.0) (2026-12-26)


### Bug Fixes

* **deps:** ezhttp 0.29.0 ([#31](https://github.com/Emerging-Patterns/ezmcp/issues/31)) ([41f266b](https://github.com/Emerging-Patterns/ezmcp/commit/41f266b2ce7c86b07b96a4c2149c2685cc1dc63f))

## [0.5.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.4.0...v0.5.0) (2026-11-16)


### Bug Fixes

* **deps:** ezjson 1.5.0, ezhttp 0.26.0 ([#26](https://github.com/Emerging-Patterns/ezmcp/issues/26)) ([68ce3c4](https://github.com/Emerging-Patterns/ezmcp/commit/68ce3c43302b120c2434cb777d8cbebbdf560f3a))

## [0.4.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.3.0...v0.4.0) (2026-11-16)


### ⚠ BREAKING CHANGES

* **lint:** the serves that take a context take their address as one `addr: String & U32` pair, `(host, port)`, where they took `host, port`:
    - `http.serve_with(~C, ~run, ~srv, ~path, ~origins, ctx, addr: String & U32, limit, max)`
    - `http.serve_from(~C, ~srv, ~run, ~path, ~origins, ctx, addr: String & U32, limit, max)`
    - `http.serve_forever_with(~C, ~run, ~srv, ~path, ~origins, ctx, addr: String & U32, max)`
    - `http.serve_forever_from(~C, ~srv, ~run, ~path, ~origins, ctx, addr: String & U32, max)`

### Features

* **lint:** ez 1.16.0, bolt 1.65.0; serves take their address as a (host, port) pair ([#23](https://github.com/Emerging-Patterns/ezmcp/issues/23)) ([ec9fdf7](https://github.com/Emerging-Patterns/ezmcp/commit/ec9fdf7204c6494f9b381199482b16f38128bf50))

## [0.3.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.2.0...v0.3.0) (2026-11-09)


### Bug Fixes

* **deps:** import ezjson and ezhttp by hub name ([#20](https://github.com/Emerging-Patterns/ezmcp/issues/20)) ([fb7176c](https://github.com/Emerging-Patterns/ezmcp/commit/fb7176c7e17179aefcfca88869c5cbdbb6c0bef0))

## [0.2.0](https://github.com/Emerging-Patterns/ezmcp/compare/v0.1.0...v0.2.0) (2026-11-07)


### ⚠ BREAKING CHANGES

* the type `Server.Tool` and its constructor `Tool{...}` are renamed `Server.ToolSpec` and `ToolSpec{...}`. ezmcp now imports ezhttp at 2b918f5 (0x7367809738fddd234b8d2bed772ad2cf) instead of cab153b.

### Features

* **nix:** build and check on x86_64-linux, aarch64-linux and aarch64-darwin ([#15](https://github.com/Emerging-Patterns/ezmcp/issues/15)) ([c8d39ce](https://github.com/Emerging-Patterns/ezmcp/commit/c8d39cebc58c7a967d4b22f0dd8fd97e60f23c45))
* rename Server.Tool to Server.ToolSpec, so ezmcp checks on bend 2.0.40 ([#18](https://github.com/Emerging-Patterns/ezmcp/issues/18)) ([d817402](https://github.com/Emerging-Patterns/ezmcp/commit/d8174023acb36b15d5443e64d678df9a1c43951f))

## 0.1.0 (2026-10-27)


### ⚠ BREAKING CHANGES

* `http.serve_with` and `http.serve_forever_with` take a last argument `max`, the most connections served at once (0: no limit). `http.serve` and `http.serve_forever` serve connections concurrently with no limit; pass `max` 1 to a `_with` serve to keep one call at a time. An https endpoint's TLS reads `BEND_LIBSSL`; `EZ_LIBSSL` is gone.

### Features

* let a tool runner refuse a call with a JSON-RPC error ([#5](https://github.com/Emerging-Patterns/ezmcp/issues/5)) ([1ca72a5](https://github.com/Emerging-Patterns/ezmcp/commit/1ca72a5934855442d60c15a38206ff2f067ebfb4))
* MCP 2025-06-18 servers and clients under a spec cited from the protocol ([#1](https://github.com/Emerging-Patterns/ezmcp/issues/1)) ([d8bdf40](https://github.com/Emerging-Patterns/ezmcp/commit/d8bdf40d35dd99262ce51e7e6bc27746079e1da5))
* OpenAPI documents as tool tables, and servers built at run time ([#12](https://github.com/Emerging-Patterns/ezmcp/issues/12)) ([f6aea73](https://github.com/Emerging-Patterns/ezmcp/commit/f6aea736498c9976bb463b31455395c7255f9769))
* serve HTTP on ezhttp's serve_with, a fork per connection ([#10](https://github.com/Emerging-Patterns/ezmcp/issues/10)) ([fe28cca](https://github.com/Emerging-Patterns/ezmcp/commit/fe28cca3cbc1cecf788141c0237c58cc79ded307))
* serve with a context the runner is given on every call ([#6](https://github.com/Emerging-Patterns/ezmcp/issues/6)) ([3c1af3a](https://github.com/Emerging-Patterns/ezmcp/commit/3c1af3a8975b34ccf9853e8e3a36468f536851b1))
* speak MCP 2025-03-26, 2025-06-18 and 2025-11-25 ([#4](https://github.com/Emerging-Patterns/ezmcp/issues/4)) ([fdfeec6](https://github.com/Emerging-Patterns/ezmcp/commit/fdfeec67c49fc31d8e9ca34103e517b0e2f98a64))


### Bug Fixes

* **deps:** ezhttp v0.14.0 ([#3](https://github.com/Emerging-Patterns/ezmcp/issues/3)) ([e49a147](https://github.com/Emerging-Patterns/ezmcp/commit/e49a147a1bb06cefd901739cb9931bcdf0c36169))

## Changelog
