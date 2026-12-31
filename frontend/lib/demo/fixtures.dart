import 'models.dart';

List<Person> peopleSeed() => [
  Person(0, 'Minh Anh', 'minhanh'),
  Person(1, 'Thanh Hà', 'thanhha'),
  Person(2, 'Quang Huy', 'quanghuy'),
  Person(3, 'Bảo Ngọc', 'baongoc'),
  Person(4, 'Đức Minh', 'ducminh'),
  Person(5, 'Linh Chi', 'linhchi'),
  Person(6, 'Hoàng Nam', 'hoangnam'),
  Person(7, 'Tuệ An', 'tuean'),
  Person(8, 'Gia Bảo', 'giabao'),
  Person(9, 'Khánh Vy', 'khanhvy'),
  Person(10, 'Quốc Duy', 'quocduy'),
  Person(11, 'Mai Phương', 'maiphuong'),
  Person(12, 'Anh Khoa', 'anhkhoa'),
  Person(13, 'Đình Long', 'dinhlong'),
];
const examples = ['maiphuong', 'anhkhoa', 'thanhha'];
const samples = [0, 3, 2, 1, 5, 4, 7, 6];
const captions = [
  ('Chiều nay có đủ mặt tụi mình.', 'Everyone made it for golden hour.'),
  ('Hẹn cà phê trước giờ học nhé?', 'Coffee before class?'),
  ('Sếp đang giám sát.', 'My supervisor is watching.'),
  ('Thành phố vừa lên đèn.', 'City lights just came on.'),
  ('Hạ Long yên ả.', 'A quiet day in Ha Long.'),
  ('Một chút nắng cho cậu.', 'A bit of sunshine for you.'),
  ('Lần sau lại đi cùng nhau nhé!', 'Same time next year?'),
  ('Nắng cuối ngày.', 'Last light of the day.'),
  ('Bữa trưa muộn.', 'Late lunch.'),
  ('Rẽ vào một con phố nhỏ.', 'Down a little side street.'),
  ('Leo tới đây là đáng rồi.', 'Worth the hike.'),
  ('Ai muốn đi dạo nào?', 'Who wants a walk?'),
  ('Bữa sáng Chủ nhật.', 'Sunday breakfast.'),
  ('Đường xuống biển.', 'Down to the sea.'),
  ('Hẹn gặp ở Đà Nẵng.', 'See you in Da Nang.'),
  ('Chào tân sinh viên!', 'Welcome to campus!'),
  ('Hồ nước trong veo.', 'Clear as glass.'),
  ('Nhớ mùi của biển.', 'Missing the ocean air.'),
  ('Trên một chiếc thuyền nhỏ.', 'On a little boat.'),
  ('Đêm nhạc đầu tiên.', 'First concert.'),
  ('Thức từ năm giờ sáng.', 'Up since five.'),
  ('Nhìn thành phố từ trên cao.', 'Above the city.'),
  ('Đội leo núi cuối tuần.', 'Weekend hiking crew.'),
  ('Đi lạc trong ngõ nhỏ.', 'Lost in the alleyways.'),
  ('Chỉ nghe tiếng sóng.', 'Just the sound of waves.'),
  ('Bầu trời rực lửa.', 'The sky is on fire.'),
  ('Một sáng mờ sương.', 'A misty morning.'),
  ('Chờ cà phê nhỏ giọt.', 'Waiting for the coffee.'),
  ('Ở đây lạnh thật.', 'Freezing up here.'),
  ('Lại là tụi mình.', 'The gang is back.'),
];
List<Shot> shotSeed(DateTime now) => List.generate(captions.length, (i) {
  final (vi, en) = captions[i];
  final own = i % 4 == 3;
  final time = now.subtract(
    Duration(minutes: i < 4 ? [3, 19, 46, 120][i] : i * i * 68),
  );
  return Shot(
    's$i',
    own ? 0 : 1 + i % 8,
    time,
    own ? {1, 2, 4} : {0},
    sample: i,
    caption: vi,
    translation: en,
    viewers: own ? {1, 2} : <int>{},
    reactions: own
        ? {1: 0, 2: 1}
        : i % 5 == 2
        ? {0: 0}
        : {},
  );
});
List<Notice> noticesSeed(DateTime now) => [
  Notice(
    NoticeKind.photo,
    1,
    now.subtract(const Duration(minutes: 3)),
    shot: 's0',
  ),
  Notice(NoticeKind.request, 9, now.subtract(const Duration(minutes: 10))),
  Notice(
    NoticeKind.reacted,
    2,
    now.subtract(const Duration(minutes: 27)),
    shot: 's3',
  ),
  Notice(
    NoticeKind.accepted,
    5,
    now.subtract(const Duration(hours: 4)),
    read: true,
  ),
  Notice(
    NoticeKind.request,
    10,
    now.subtract(const Duration(days: 1)),
    read: true,
  ),
  Notice(
    NoticeKind.photo,
    7,
    now.subtract(const Duration(days: 1, minutes: 15)),
    shot: 's6',
    read: true,
  ),
  Notice(
    NoticeKind.reacted,
    1,
    now.subtract(const Duration(days: 2)),
    shot: 's7',
    read: true,
  ),
];
List<Device> devicesSeed(DateTime now) => [
  (name: 'Safari · iPad', time: now.subtract(const Duration(hours: 3))),
  (name: 'Chrome · Android', time: now.subtract(const Duration(days: 2))),
];
