# Short Break

Ứng dụng thanh menu macOS nhắc nghỉ mắt mỗi 20 phút, đi bộ mỗi 45 phút và tập thở lúc 11h và 14h. Bấm biểu tượng lá để thử lời nhắc, tạm dừng hoặc chỉnh lịch. Cài đặt và số lần bắt đầu nghỉ được lưu trên máy.

Nhấn **Bắt đầu** trên banner để đếm ngược 20 giây nghỉ mắt, 5 phút đi bộ hoặc 2 phút tập thở. Banner tự ẩn khi hết giờ. Trong bài thở, vòng tròn nở ra trong 4 giây hít vào và thu lại trong 6 giây thở ra.

Menu hiển thị thời gian còn lại đến lần nghỉ mắt và đi bộ tiếp theo. Mục **Thử banner** cho phép thử cả ba hoạt động mà không tăng số lần nghỉ.

## Build

Cần macOS 13 trở lên và Xcode hoặc Command Line Tools có Swift và SDK macOS.

```sh
./build.sh
open "build/Short Break.app"
```

Bản build dùng chữ ký ad hoc và kiến trúc của máy đang build. Để dùng tính năng mở khi đăng nhập, đặt ứng dụng trong Applications trước khi bật tùy chọn trong Cài đặt.
