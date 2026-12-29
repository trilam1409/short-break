# Short Break

Ứng dụng thanh menu macOS nhắc nghỉ mắt mỗi 20 phút, đi bộ mỗi 60 phút và tập thở lúc 11h và 14h. Bấm biểu tượng lá để thử lời nhắc, tạm dừng hoặc chỉnh lịch. Cài đặt và số lần bắt đầu nghỉ được lưu trên máy.

## Build

Cần macOS 13 trở lên và Xcode hoặc Command Line Tools có Swift và SDK macOS.

```sh
./build.sh
open "build/Short Break.app"
```

Bản build dùng chữ ký ad hoc và kiến trúc của máy đang build. Để dùng tính năng mở khi đăng nhập, đặt ứng dụng trong Applications trước khi bật tùy chọn trong Cài đặt.
