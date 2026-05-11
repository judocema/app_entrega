class Entrega {
  final int? id;
  final int farmaciaId;
  final int quantidade;
  final DateTime data;

  Entrega({
    this.id,
    required this.farmaciaId,
    required this.quantidade,
    required this.data,
  });

  factory Entrega.fromJson(Map<String, dynamic> json) {
    // Debug
    print('🔍 Entrega.fromJson recebeu: $json');
    
    DateTime parsedDate;
    try {
      String dataStr = json['data'].toString();
      // Pega apenas YYYY-MM-DD se vier com hora
      if (dataStr.contains(' ')) {
        dataStr = dataStr.split(' ')[0];
      }
      parsedDate = DateTime.parse(dataStr);
    } catch (e) {
      print('❌ Erro ao fazer parse da data: $e');
      parsedDate = DateTime.now();
    }

    return Entrega(
      id: json['identregas'] as int?,
      farmaciaId: json['farmacias_idfarmacias'] as int? ?? 0,
      quantidade: json['quantidade'] as int? ?? 0,
      data: parsedDate,
    );
  }
}