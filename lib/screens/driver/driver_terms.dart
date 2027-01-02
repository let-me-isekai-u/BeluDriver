// Tài xế Đông Dương, dự thảo 01/2026/TTHT-ĐD, phiên bản 1.1.
const driverTermsTitle =
    'Thỏa thuận hợp tác, điều khoản sử dụng và chính sách bảo vệ dữ liệu cá nhân';
const driverTermsApp = 'Ứng dụng Tài xế Đông Dương';
const driverTermsVersion =
    'Dự thảo số 01/2026/TTHT-ĐD, phiên bản 1.1, cập nhật ngày 18/12/2026.';
const driverTermsEffectiveDate =
    'Ngày áp dụng dự kiến 01/01/2027, sau khi Công ty phê duyệt và công bố. Hiệu lực đối với '
    'từng Tài xế được xác định theo Điều 9.';

const driverTermsArticles = <String, List<String>>{
  'Điều 1. Các bên và phạm vi thỏa thuận': [
    'Bên A (Công ty). Công ty CP Công nghệ và Quản lý Vận tải Đông Dương, mã số doanh nghiệp '
        '0111506909. Trụ sở tại Tầng 4, Số 11, Lô TT01, Khu đô thị HDMon City, Phường Từ Liêm, '
        'Thành phố Hà Nội, Việt Nam. Bên A giao kết thông qua người đại diện theo pháp luật hoặc '
        'người được ủy quyền hợp lệ. Thông tin người giao kết và căn cứ đại diện được thể hiện tại '
        'phần ký hoặc trong xác nhận giao kết điện tử.',
    'Bên B (Tài xế). Cá nhân đứng tên tài khoản trên ứng dụng Tài xế Đông Dương, được xác định '
        'bằng thông tin trên hồ sơ đăng ký đã xác minh. Tài xế hoạt động cho một đơn vị vận tải '
        'cung cấp thông tin đơn vị và căn cứ được phép sử dụng xe, thực hiện hoặc đăng chuyến. Việc '
        'giao kết thay đơn vị vận tải cần có thẩm quyền đại diện.',
    'Thỏa thuận điều chỉnh việc sử dụng ứng dụng để nhận, thực hiện và đăng chuyến, đối soát, '
        'nhận ưu đãi và xử lý dữ liệu cá nhân. Mỗi chuyến phải xác định đơn vị đủ điều kiện chịu '
        'trách nhiệm vận chuyển. Công ty chịu trách nhiệm về nền tảng và phần dịch vụ mình thực '
        'hiện, bao gồm nghĩa vụ vận tải khi Công ty đứng tên vận chuyển. Vận hành Nhà xe bằng mã QR '
        'theo thỏa thuận của Nhà xe và quy trình riêng.',
    'Tài xế tự chọn thời điểm sử dụng ứng dụng và chuyến muốn nhận. Các quyền và nghĩa vụ về '
        'lao động, bảo hiểm hoặc vận tải được xác định theo bản chất quan hệ, cách tổ chức công '
        'việc thực tế và pháp luật áp dụng. Bộ luật Lao động, Điều 13 và quy định về hoạt động vận '
        'tải đường bộ.',
  ],
  'Điều 2. Đăng ký, xác minh và điều kiện hoạt động': [
    'Tài xế cung cấp thông tin đầy đủ, chính xác, xác thực thông tin liên hệ theo yêu cầu và '
        'hoàn tất hồ sơ xác minh tài xế, phương tiện. Tài xế giữ kín mật khẩu, mã xác minh và báo '
        'ngay khi mất quyền kiểm soát tài khoản. Cấm cho mượn, chuyển nhượng tài khoản, dùng giấy '
        'tờ của người khác hoặc giao chuyến cho người hay xe ngoài hồ sơ đã được xác nhận.',
    'Tài xế và phương tiện phải đáp ứng điều kiện pháp luật đối với loại hình vận tải. Hồ sơ có '
        'thể gồm giấy phép lái xe, giấy tờ định danh, ảnh chân dung, thông tin đăng ký xe, đăng '
        'kiểm, phù hiệu, bảo hiểm và giấy tờ liên quan. Tài xế cập nhật khi thay xe, thay đơn vị '
        'vận tải, giấy tờ hết hạn, bị đình chỉ hoặc thu hồi. Việc duyệt hồ sơ trên ứng dụng chỉ xác '
        'nhận điều kiện sử dụng tính năng của Công ty.',
    'Công ty xem xét hồ sơ, thông báo kết quả và lý do cần bổ sung hoặc từ chối trong phạm vi '
        'pháp luật cho phép. Tài xế chọn vùng hoạt động khi đăng ký và có thể chọn tối đa ba tỉnh, '
        'thành phố hợp lệ trong vùng đó. Quyền nhận chuyến còn phụ thuộc vào phạm vi vùng, tuyến '
        'hoặc nhóm áp dụng, trạng thái chuyến và số dư cần thiết. Khi cần đổi vùng, Tài xế liên hệ '
        'hỗ trợ để cập nhật và chọn lại phạm vi hoạt động.',
  ],
  'Điều 3. Quyền của Tài xế và thực hiện chuyến': [
    'Tài xế có quyền tự chọn chuyến, xem giá và các khoản liên quan trước khi quyết định, được '
        'ghi nhận tiền chuyến và tiền thưởng đủ điều kiện, xem lịch sử giao dịch, yêu cầu đối soát '
        'và khiếu nại. Tài xế có quyền từ chối yêu cầu trái luật hoặc mất an toàn. Số chuyến và thu '
        'nhập phụ thuộc vào nhu cầu, chuyến thực hiện và chương trình áp dụng.',
    'Trước khi nhận, Tài xế kiểm tra điểm đón, giờ đón, điểm trả, số khách hoặc loại hàng, loại '
        'xe, giá, phương thức thanh toán, phí và số tiền phải có trong ví. Sau khi nhận, Tài xế '
        'dùng đúng xe và tài khoản, phục vụ đúng thông tin đã xác nhận, cập nhật trạng thái trung '
        'thực và chỉ thu số tiền khách còn phải trả. Thay đổi cước hoặc điều kiện chuyến cần được '
        'các bên liên quan xác nhận và xử lý qua kênh chính thức.',
    'Tài xế tuân thủ quy định về an toàn giao thông, số người được chở, thời gian lái xe và '
        'hàng hóa được phép vận chuyển. Cấm lái xe khi có nồng độ cồn hoặc sử dụng chất cấm, thao '
        'tác điện thoại trái quy định, đe dọa, quấy rối, phân biệt đối xử, thu sai cước và báo hoàn '
        'thành chuyến chưa thực hiện.',
    'Khi khách vắng, thông tin sai hoặc xe gặp sự cố, Tài xế báo hỗ trợ và cung cấp mã chuyến. '
        'Khi có tai nạn, Tài xế ưu tiên an toàn, liên hệ cơ quan chức năng và bảo hiểm khi cần, rồi '
        'thông báo cho đơn vị vận tải và Công ty. Chuyến quá giờ đón mà chưa có người nhận không '
        'còn được nhận và có thể bị hệ thống hủy. Chuyến đã nhận hoặc đang chạy cần xử lý theo tình '
        'trạng thực tế và hướng dẫn hỗ trợ.',
  ],
  'Điều 4. Chuyến do Tài xế đăng': [
    'Đăng đơn môi giới. Tài xế có hồ sơ đã duyệt có thể gửi số điện thoại khách, mô tả, giá '
        'chào và khoản chia cho người đăng. Tài xế bảo đảm có quyền đăng chuyến, có căn cứ hợp pháp '
        'để cung cấp dữ liệu khách và nhập đúng thông tin. Công ty bổ sung thông tin hành trình, '
        'kiểm tra và duyệt trước khi công bố. Việc gửi đơn rút gọn không yêu cầu Tài xế đã chọn '
        'tuyến hoặc tỉnh của chuyến.',
    'Công bố và liên hệ. Đơn đã duyệt có thể xuất hiện trong nhóm chung của miền chuyến đi và '
        'nhóm tỉnh, thành phố ở điểm đón hoặc trả theo phạm vi hệ thống. Trên thẻ đơn rút gọn, số '
        'liên hệ của khách được che. Thông tin đầy đủ được cung cấp cho người đăng và người đã nhận '
        'khi xem chi tiết. Tài xế chỉ dùng thông tin này để thực hiện công việc liên quan tới '
        'chuyến.',
    'Hủy đơn và trách nhiệm. Người đăng có thể hủy đơn đang chờ duyệt hoặc chưa có người nhận. '
        'Khi đã có người nhận, các bên liên hệ hỗ trợ để xử lý việc hủy và đối soát. Tài xế không '
        'tự nhận đơn của mình, tạo đơn khống, đăng trùng để trục lợi, thông đồng hoặc mượn hồ sơ để '
        'hưởng ưu đãi. Người nhận thực hiện nghĩa vụ tại Điều 3. Người đăng phối hợp sửa sai và '
        'giải quyết phát sinh.',
  ],
  'Điều 5. Cước, phí nền tảng và ưu đãi miễn phí': [
    '1. Chuyến khách đặt. Phí nền tảng được tính trên giá chuyến đã chốt theo tỷ lệ của chuyến. '
        'Với chuyến áp dụng voucher do Công ty tài trợ, cơ sở tính phí là giá trước voucher. Chuyến '
        'trả sau trừ khoản phí phải chịu khi nhận. Tài xế thu số tiền khách còn phải '
        'trả. Nếu có khoản tài trợ voucher, hệ thống ghi có khoản tài trợ khi hoàn thành. Chuyến '
        'trả trước ghi có vào Ví ký quỹ số tiền bằng giá chuyến trừ phí áp dụng khi hoàn thành, '
        'cùng việc đối soát các khoản khấu trừ hợp pháp nếu phát sinh.',
    '2. Chuyến Tài xế đăng. Tỷ lệ phí của người đăng và người nhận được chốt khi đơn môi giới '
        'được tạo hoặc duyệt thành chuyến, theo cấu hình ưu tiên vùng hành trình rồi đến mức toàn '
        'hệ thống. Khi nhận đơn, tài xế phải ký quỹ theo mức tối thiểu của loại chuyến hoặc tiền '
        'cắt, lấy số lớn hơn. Phí người nhận tính riêng trên giá chào sau ưu đãi. Khi hoàn thành, '
        'hệ thống hoàn phần cọc vượt tiền cắt về từng ví đã trừ và cộng tiền cắt sau phí vào Ví '
        'thu nhập của người đăng. Phí người đăng tính trên tiền cắt.',
    'Ví dụ. Với mức cọc 50.000 đồng, tiền cắt 20.000 đồng và cả hai mức phí bằng 0, người nhận '
        'cọc 50.000 đồng. Khi hoàn thành, người nhận được hoàn 30.000 đồng và người đăng nhận '
        '20.000 đồng vào Ví thu nhập.',
    '3. Phí chuyến khách đặt được tính theo tỷ lệ đã chốt trên chuyến, không phụ thuộc số đơn '
        'đã đăng. Riêng chuyến môi giới, người nhận có ít nhất 100 đơn môi giới do mình đăng '
        'được duyệt được miễn phí phía người nhận nếu chính sách của chuyến cho phép. Khoản chia '
        'và phí phía người đăng vẫn được tính theo chuyến.',
    '4. Công bố và đối soát. Công ty cung cấp thông tin giá, khoản chia, phí và số dự kiến thu '
        'hoặc ghi có trước khi Tài xế xác nhận giao dịch, qua ứng dụng hỗ trợ hoặc thông báo chính '
        'thức. Biểu phí mới áp dụng cho giao dịch thuộc phạm vi và thời điểm công bố. Khoản đã chốt '
        'được xử lý theo điều kiện đã ghi nhận và chỉ điều chỉnh khi có căn cứ đối soát, thỏa thuận '
        'hợp pháp hoặc yêu cầu pháp luật.',
  ],
  'Điều 6. Hai ví, rút tiền, hoàn tiền và thuế': [
    '1. Ví ký quỹ ghi nhận tiền nạp và thu nhập từ chuyến khách đặt. Ví thu nhập ghi nhận tiền '
        'cắt từ đơn đã đăng, tiền thưởng và điều chỉnh thưởng. Khi nhận chuyến, hệ thống trừ Ví '
        'ký quỹ trước rồi trừ phần thiếu từ Ví thu nhập. Nếu tổng số dư không đủ, hệ thống không '
        'trừ tiền và thông báo số tiền cần nạp thêm. Tài xế có thể xem lịch sử theo từng ví.',
    '2. Nạp tiền và đối soát. Tài xế nạp theo đúng tài khoản nhận, số tiền và nội dung chuyển '
        'khoản do hệ thống cung cấp. Công ty ghi có sau khi xác nhận được giao dịch hoặc đối soát '
        'thành công. Khi có sai lệch hoặc kết quả chưa rõ, Tài xế gửi mã giao dịch và chứng từ để '
        'kiểm tra trước khi chuyển hoặc yêu cầu lại.',
    '3. Rút tiền. Tài xế có hồ sơ đã duyệt chọn ví và cung cấp thông tin tài khoản ngân hàng '
        'hợp lệ. Số tiền yêu cầu là số đồng nguyên dương, lớn hơn phí và không vượt số dư khả dụng '
        'của ví đã chọn. Hệ thống tạm trừ toàn bộ số tiền yêu cầu, số thực nhận bằng số tiền yêu '
        'cầu trừ phí đã chốt. Nếu yêu cầu bị từ chối, toàn bộ số tiền được hoàn lại đúng ví và '
        'khoản phí dự kiến không bị thu. Với khoản chuyển chưa rõ kết quả, Công ty đối soát trước '
        'khi xử lý tiếp.',
    'Biểu phí mặc định khi Công ty chưa công bố biểu phí thay thế. Ví ký quỹ 1.100 đồng mỗi lần '
        'rút. Ví thu nhập tối thiểu 10.000 đồng mỗi lần. Phí tính trên toàn bộ số tiền yêu cầu '
        'và làm tròn đến đồng theo mức sau.',
    'Từ 10.000 đến 199.999 đồng, phí 15%. Từ 200.000 đến 499.999 đồng, phí 10%. Từ 500.000 đến '
        '1.000.000 đồng, phí 5%. Từ 1.000.001 đồng trở lên, phí 0%.',
    'Ví dụ, rút 100.000 đồng từ Ví ký quỹ theo biểu mặc định thì phí là 1.100 đồng, thực nhận '
        '98.900 đồng. Biểu phí, phí và số thực nhận theo giao dịch phải được thông báo trước khi '
        'gửi yêu cầu. Khi biểu phí thay đổi trước lúc xác nhận, Tài xế xem và xác nhận lại. Lệnh '
        'đang xử lý dùng phí đã chốt khi tạo lệnh.',
    '4. Hoàn khi hủy chuyến. Nếu khách hủy hợp lệ chuyến trả sau đã có tài xế nhận và chưa bắt '
        'đầu, khoản phí đã tạm trừ được hoàn về từng ví đã trừ. Khi quản trị viên hủy '
        'chuyến khách đặt đã có tài xế hoặc đang chạy, khoản cọc đã thu có thể được hoàn toàn bộ '
        'hoặc giữ toàn bộ theo kết quả xử lý. Đơn môi giới hủy trước '
        'khi có người nhận chưa phát sinh khoản ký quỹ. Trường hợp đã phát sinh tiền, Công ty đối '
        'soát và thông báo căn cứ hoàn, điều chỉnh hoặc từ chối.',
    '5. Thuế, hóa đơn và chứng từ. Mỗi bên thực hiện nghĩa vụ theo vai trò thực tế. Tài xế cung '
        'cấp thông tin thuế khi pháp luật yêu cầu. Công ty ghi nhận khoản khấu trừ, khai, nộp thay '
        'và cung cấp chứng từ khi có nghĩa vụ. Quy định quản lý thuế trên nền tảng số và quy định '
        'về thuế đối với hộ và cá nhân kinh doanh.',
  ],
  'Điều 7. Thưởng, hỗ trợ và xử lý tranh chấp': [
    '1. Quyền tham gia chương trình thưởng. Tài xế được xem điều kiện, mốc đạt, tiến độ, khoản '
        'chờ tổng kết và lịch sử chi trên phiên bản ứng dụng hỗ trợ. Chương trình được áp dụng theo '
        'vai trò người đăng hoặc người nhận, vùng của chuyến, thời điểm hoàn thành, phiên bản của '
        'kỳ và các điều kiện đã công bố. Chỉ đơn môi giới đủ điều kiện, đã hoàn thành giữa hai tài '
        'xế khác nhau mới được tính. Điều kiện về giá hoặc thời lượng tối thiểu áp dụng khi thể lệ '
        'có quy định. Kỳ thưởng tính theo giờ Việt Nam.',
    '2. Mốc thưởng theo bộ chương trình khởi tạo. Mức dưới đây áp dụng khi chương trình tương '
        'ứng còn hiệu lực và phiên bản đó áp dụng cho kỳ của Tài xế. Số tiền thưởng tính bằng đồng.',
    'Đăng đơn theo ngày. 4 đơn được 12.000, 7 đơn được 28.000, 10 đơn được 50.000, 15 đơn được '
        '85.000. Chi một lần theo mốc cao nhất đạt được khi tổng kết ngày.',
    'Đăng đơn theo tháng. 40 đơn được 80.000, 80 đơn được 200.000, 120 đơn được 350.000, 180 '
        'đơn được 550.000, 250 đơn được 800.000, 500 đơn được 2.000.000. Chi cộng dồn khi đạt từng '
        'mốc, tối đa 3.980.000 nếu đạt đủ sáu mốc theo chương trình.',
    'Đơn đăng đầu tiên hoàn thành. Thưởng 50.000 đồng một lần cho Tài xế đủ điều kiện lần đầu. '
        'Lịch sử đơn đã hoàn thành trước chương trình được dùng để kiểm tra điều kiện.',
    'Nhận đơn theo ngày. 4 đơn được 12.000, 7 đơn được thêm 40.000, tổng 52.000 nếu đạt cả hai '
        'mốc. Chi khi đạt mốc.',
    '3. Chi và điều chỉnh thưởng. Hệ thống tự ghi có thưởng mới vào Ví thu nhập khi đủ điều '
        'kiện chi. Khoản chờ tổng kết chưa phải số dư có thể rút. Sai lệch hoặc gian lận có căn cứ '
        'được xử lý bằng giao dịch điều chỉnh có lý do và có thể đối soát. Cảnh báo bất thường là '
        'căn cứ để kiểm tra. Tài xế có quyền yêu cầu Công ty xem xét lại kết quả.',
    '4. Trách nhiệm và hạn chế tài khoản. Công ty vận hành nền tảng, bảo vệ dữ liệu, ghi nhận '
        'giao dịch, tiếp nhận yêu cầu và khắc phục sai sót thuộc trách nhiệm của mình. Tài xế và '
        'đơn vị vận tải chịu trách nhiệm về phần việc, phương tiện và dịch vụ do mình thực hiện. '
        'Bồi thường được xác định theo nghĩa vụ, thiệt hại, lỗi, quan hệ nhân quả và pháp luật. '
        'Quyền của hành khách và bên thứ ba được bảo lưu.',
    'Công ty có thể tạm hạn chế chức năng liên quan hoặc khoản đang đối soát khi hồ sơ hết hiệu '
        'lực, có nguy cơ mất an toàn, dấu hiệu gian lận, tranh chấp hoặc yêu cầu hợp pháp của cơ '
        'quan có thẩm quyền. Công ty thông báo lý do, phạm vi và cách yêu cầu xem xét lại, trừ '
        'trường hợp pháp luật hạn chế hoặc cần xử lý khẩn cấp. Tài xế có quyền nhận số dư hợp lệ '
        'sau khi hoàn tất đối soát.',
    '5. Hỗ trợ và tranh chấp. Tài xế gửi mã chuyến hoặc giao dịch, mô tả và chứng từ cần thiết '
        'tới hotro@datxedongduong.com hoặc gọi 0379 550 130. Công ty xác nhận tiếp nhận và thông '
        'báo thời hạn dự kiến. Tài xế được bổ sung bằng chứng, đề nghị xem xét lại và yêu cầu cơ '
        'quan có thẩm quyền hoặc Tòa án giải quyết theo pháp luật Việt Nam.',
  ],
  'Điều 8. Chính sách bảo vệ dữ liệu cá nhân': [
    '1. Bên phụ trách và dữ liệu xử lý. Công ty quyết định mục đích xử lý đối với dữ liệu tài '
        'khoản, thông tin liên hệ, hồ sơ định danh và xác minh, ảnh giấy tờ và chân dung, phương '
        'tiện, vùng và tuyến, chuyến và trao đổi hỗ trợ, tài khoản nhận tiền, giao dịch, nhật ký sử '
        'dụng và hồ sơ giao kết phát sinh. Ảnh chân dung được kiểm tra chất lượng và dùng để duyệt '
        'hồ sơ. Việc nhận dạng sinh trắc học, nếu triển khai, phải được thông báo và xử lý theo căn '
        'cứ pháp luật phù hợp.',
    '2. Mục đích và căn cứ. Công ty dùng dữ liệu để xác thực, bảo vệ tài khoản, xét duyệt hồ '
        'sơ, kết nối và thực hiện chuyến, thanh toán, thống kê nội bộ, phòng chống gian lận, xử lý '
        'sự cố và thực hiện nghĩa vụ pháp luật. Với mục đích cần sự đồng ý, Công ty thông báo và '
        'xin đồng ý theo mục đích. Tài xế có thể từ chối hoặc rút lại đồng ý theo pháp luật. Công '
        'ty thông báo ảnh hưởng nếu dữ liệu là điều kiện cần để cung cấp một tính năng.',
    '3. Vị trí của tài xế xe ghép. Tài xế chủ động bật hoặc tắt “Chia sẻ vị trí khi làm việc”. '
        'Khi bật và thiết bị cho phép, ứng dụng có thể gửi tọa độ, thời điểm, độ chính xác và thông '
        'tin di chuyển có sẵn, kể cả khi hoạt động nền. Bản đồ điều hành dành cho quản trị viên cấp '
        'cao được phân quyền và chỉ dùng vị trí gần nhất. Công ty không cung cấp vị trí trực tiếp '
        'cho khách xe ghép qua tính năng này. Tài xế có thể tắt chia sẻ trong ứng dụng để dừng gửi '
        'và gỡ vị trí khi máy chủ ghi nhận, hoặc thu hồi quyền vị trí trên thiết bị để dừng thu '
        'thập. Điểm quá 24 giờ bị loại khỏi bản đồ và được dọn định kỳ. Chế độ QR của Nhà xe áp '
        'dụng quy trình vị trí riêng.',
    '4. Thống kê thiết bị và đo lượt cài đặt. Tùy phiên bản, khi có phiên đăng nhập hợp lệ, ứng '
        'dụng có thể gửi loại thiết bị, hãng, mẫu máy, phiên bản hệ điều hành, phiên bản ứng dụng '
        'và thời điểm sử dụng gắn với tài khoản để thống kê nội bộ. Một số phiên bản có thể gửi mặc '
        'định và tiếp tục tôn trọng lựa chọn từ chối đã lưu từ bản trước. Tài xế có thể liên hệ '
        'Công ty để thực hiện quyền đối với dữ liệu này.',
    'Ứng dụng tích hợp Firebase Analytics và Meta App Events để đo lượt mở đầu tiên, kích hoạt '
        'và hiệu quả chiến dịch cài đặt. Chế độ thu thập phụ thuộc nền tảng, bản phát hành, cấu '
        'hình và quyền trên thiết bị. Trên iOS, Meta App Events chỉ khởi động khi Tài xế cho phép '
        'theo dõi qua App Tracking Transparency. Công ty không gửi nội dung hồ sơ định danh, GPS '
        'chuyến hay giao dịch ví sang các SDK đo cài đặt.',
    '5. Người nhận và nơi xử lý dữ liệu. Dữ liệu cần thiết có thể được cung cấp cho bên liên '
        'quan đến chuyến, nhân sự được phân quyền, nhà cung cấp dịch vụ xác minh, hạ tầng lưu trữ, '
        'Abenla để gửi mã SMS, TrackAsia cho bản đồ, Google Firebase cho thông báo và đo lường, '
        'Meta để đo lường, ngân hàng và SePay để xử lý hoặc đối soát giao dịch, và cơ quan có thẩm '
        'quyền khi có căn cứ pháp luật. Công ty giới hạn quyền truy cập hồ sơ xác minh. Ảnh đại '
        'diện và thông tin chuyến có thể xuất hiện theo chức năng đã thông báo. Công ty không bán '
        'dữ liệu cá nhân.',
    'Nhà cung cấp dịch vụ quốc tế có thể xử lý dữ liệu ngoài Việt Nam theo cấu hình dịch vụ. '
        'Nếu phát sinh chuyển dữ liệu cá nhân ra nước ngoài, Công ty thực hiện nghĩa vụ thông báo, '
        'bảo vệ dữ liệu và các thủ tục pháp luật áp dụng đối với luồng xử lý đó.',
    '6. Lưu giữ và an toàn. Phiên tải ảnh xác minh tạm có thời hạn 24 giờ kể từ khi tạo hoặc '
        'lần tải hợp lệ gần nhất. Tệp tạm được xử lý khi nộp hồ sơ hoặc dọn theo lịch đối với phiên '
        'hết hạn. Dữ liệu thống kê theo ngày được giữ trong 365 ngày. Hồ sơ cấu hình thiết bị được '
        'dọn sau 365 ngày không hoạt động. Khi xóa tài khoản thành công, hệ thống xóa thống kê '
        'thiết bị gắn với tài khoản.',
    'Công ty lưu hồ sơ tài khoản và xác minh trong thời gian cần để quản lý điều kiện hoạt '
        'động, xử lý yêu cầu và thực hiện nghĩa vụ pháp luật. Hồ sơ giao kết, chuyến và thanh toán '
        'được lưu theo mục đích đối soát, giải quyết tranh chấp và quy định vận tải, kế toán, thuế. '
        'Hết căn cứ hoặc thời hạn lưu, dữ liệu được xóa hoặc khử nhận dạng theo quy định. Công ty '
        'xác thực quyền truy cập và giới hạn người được xem giấy tờ xác minh.',
    '7. Quyền của Tài xế. Tài xế có quyền được biết, truy cập, sửa, yêu cầu cung cấp bản sao, '
        'xóa, hạn chế hoặc phản đối xử lý, rút lại đồng ý, khiếu nại, khởi kiện và yêu cầu bồi '
        'thường theo pháp luật. Tài xế có thể xem thêm chính sách bảo mật trên website và dùng mục '
        'Xóa tài khoản trong ứng dụng hoặc gửi yêu cầu qua trang yêu cầu xóa tài khoản và '
        'hotro@datxedongduong.com. Nếu ứng dụng không thể tự xóa do còn lịch sử đơn hoặc giao dịch '
        'cần xử lý, Công ty tiếp nhận qua hỗ trợ, giải thích phạm vi lưu giữ và xử lý theo luật sau '
        'khi xác minh người yêu cầu. Luật Bảo vệ dữ liệu cá nhân và Nghị định 356/2025/NĐ-CP.',
    '8. Dữ liệu của khách. Tài xế chỉ dùng thông tin của khách để thực hiện chuyến hoặc giải '
        'quyết việc liên quan. Cấm công khai, mua bán, chuyển vào nhóm ngoài nền tảng, quảng cáo '
        'hoặc liên hệ sai mục đích. Tài xế báo ngay cho Công ty khi dữ liệu bị mất, lộ hoặc bị sử '
        'dụng sai mục đích.',
    '9. Phòng chống gian lận. Khi Tài xế đăng ký, xác thực, thao tác với chuyến hoặc yêu cầu '
        'rút tiền, hệ thống có thể ghi địa chỉ IP, thời điểm, thao tác, kết quả, tài khoản liên '
        'quan và dấu hiệu từ mã ngẫu nhiên của bản cài đặt. Mã này được giữ khi đăng xuất và '
        'không lấy từ số định danh phần cứng. Nhật ký bảo mật được lưu mặc định 90 ngày. '
        'Trên trang quản trị, chỉ quản trị viên cấp cao nhất (Super admin) được xem và cấu '
        'hình tính năng truy vết này.',
    'Hệ thống đối chiếu hoạt động giữa các tài khoản để phát hiện đơn ảo, yêu cầu lặp lại '
        'hoặc dấu hiệu chiếm đoạt tài khoản. Các thao tác bất thường có thể bị giới hạn tạm '
        'thời. Việc dùng chung IP không phải là căn cứ duy nhất để chặn. Tài xế có thể đề '
        'nghị xem xét lại qua hotro@datxedongduong.com.',
  ],
  'Điều 9. Giao kết, sửa đổi và chấm dứt': [
    '1. Hình thức và hiệu lực. Hai bên có thể ký văn bản hoặc giao kết điện tử khi Công ty đã '
        'cung cấp luồng đáp ứng Điều này. Trước khi xác nhận, Tài xế được đọc toàn văn phiên bản áp '
        'dụng, kiểm tra và sửa thông tin. Thỏa thuận có hiệu lực từ thời điểm hai bên ký, hoặc khi '
        'Công ty ghi nhận chấp thuận điện tử hợp lệ và gửi xác nhận, vào hoặc sau ngày áp dụng đã '
        'công bố. Hoàn tất giao kết và được mở quyền nhận, đăng chuyến là hai bước theo điều kiện '
        'riêng tại Điều 2.',
    '2. Bằng chứng giao kết. Với giao kết điện tử, Công ty lưu toàn văn, mã và phiên bản tài '
        'liệu, tài khoản hoặc mã hồ sơ, thời điểm, kết quả xác thực và bằng chứng chấp thuận. Tài '
        'xế được nhận hoặc yêu cầu cấp lại bản giao kết và xác nhận qua hỗ trợ, kể cả sau khi đóng '
        'tài khoản nếu còn lưu và xác minh được người yêu cầu. Khi pháp luật yêu cầu chữ ký hoặc '
        'hình thức riêng, các bên thực hiện theo yêu cầu đó. Luật Giao dịch điện tử.',
    '3. Sửa đổi. Công ty thông báo trước nội dung trọng yếu thay đổi, phiên bản và thời điểm áp '
        'dụng. Công ty ghi nhận chấp thuận lại khi pháp luật hoặc nội dung thay đổi yêu cầu. Chuyến '
        'đã nhận và khoản tiền, thưởng đã phát sinh được xử lý theo điều kiện đã chốt, trừ khi pháp '
        'luật có yêu cầu khác hoặc hai bên có thỏa thuận hợp pháp.',
    '4. Chấm dứt. Tài xế có thể dừng nhận chuyến và yêu cầu chấm dứt. Công ty có thể chấm dứt '
        'khi Tài xế không đủ điều kiện, vi phạm nghiêm trọng hoặc có căn cứ pháp luật, kèm thông '
        'báo theo quy định. Hai bên vẫn hoàn tất chuyến đang thực hiện hoặc phối hợp xử lý, đối '
        'soát tiền, bảo mật dữ liệu và giải quyết yêu cầu còn tồn đọng. Nếu một phần không có hiệu '
        'lực, các phần có thể áp dụng độc lập tiếp tục có hiệu lực.',
  ],
};

const driverTermsLinks = {
  'Bộ luật Lao động, Điều 13':
      'https://vanban.chinhphu.vn/?docid=198540&lang=vi&pageid=27160',
  'quy định về hoạt động vận tải đường bộ':
      'https://vanban.chinhphu.vn/?classid=2629&docid=218764&pageid=27160',
  'Quy định quản lý thuế trên nền tảng số':
      'https://vanban.chinhphu.vn/?docid=213883&pageid=27160',
  'quy định về thuế đối với hộ và cá nhân kinh doanh':
      'https://vanban.chinhphu.vn/?classid=0&docid=219194&pageid=27160',
  'hotro@datxedongduong.com': 'mailto:hotro@datxedongduong.com',
  'chính sách bảo mật trên website': 'https://datxedongduong.com/chinh-sach',
  'trang yêu cầu xóa tài khoản':
      'https://datxedongduong.com/ho-tro/xoa-tai-khoan',
  'Luật Bảo vệ dữ liệu cá nhân':
      'https://vanban.chinhphu.vn/?docid=214590&pageid=27160&typegroupid=3',
  'Nghị định 356/2025/NĐ-CP':
      'https://vanban.chinhphu.vn/?classid=1&docid=216387&orggroupid=2&pageid=27160',
  'Luật Giao dịch điện tử':
      'https://vanban.chinhphu.vn/?classid=1&docid=208421&orggroupid=1&pageid=27160',
};
