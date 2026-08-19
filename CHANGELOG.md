## 1.0.2

- Skip Ogg padding (size 0) packets and encode varint 0 as a single byte so the CAF packet table is not truncated.

## 1.0.1

- Fix variant encoding problem

## 1.0.0

- Initial release.
