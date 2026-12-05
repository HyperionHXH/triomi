/// 下载画质高度边界（p），与 MP4/HLS 解析器接受的实际高度范围一致：
/// 拒绝 0/未知哨兵与伪造的超大分辨率，同时允许低于常见档位的真实视频。
const int minDownloadVideoHeight = 1;
const int maxDownloadVideoHeight = 16384;

bool isValidDownloadVideoHeight(int height) =>
    height >= minDownloadVideoHeight && height <= maxDownloadVideoHeight;
