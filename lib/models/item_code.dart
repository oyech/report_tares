class ItemCode {
  final int? no;
  final String kode;
  final String nama;

  const ItemCode({this.no, required this.kode, required this.nama});

  factory ItemCode.fromJson(Map<String, dynamic> json) {
    return ItemCode(
      no: json['no'] as int?,
      kode: json['kode'] as String? ?? '',
      nama: json['nama'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'no': no,
        'kode': kode,
        'nama': nama,
      };
}
