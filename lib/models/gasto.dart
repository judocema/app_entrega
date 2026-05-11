class Gasto {
  final int? id;
  final String descricao;
  final double valor;
  final DateTime dataInserido;

  Gasto({
    this.id,
    required this.descricao,
    required this.valor,
    required this.dataInserido,
  });

  /// Retorna apenas a data (sem hora)
  DateTime get displayTime => dataInserido;

  factory Gasto.fromJson(Map<String, dynamic> json) {
    // Parse seguro da data
    DateTime parsedDate;
    try {
      String dataStr = json['data_inserido'].toString();
      // Pega apenas YYYY-MM-DD se vier com hora
      if (dataStr.contains(' ')) {
        dataStr = dataStr.split(' ')[0];
      }
      parsedDate = DateTime.parse(dataStr);
    } catch (e) {
      print('❌ Erro ao fazer parse da data de gasto: $e');
      parsedDate = DateTime.now();
    }

    return Gasto(
      id: json['idgastos'] as int?,
      descricao: json['descricao'] as String? ?? 'Sem descrição',
      valor: (json['valor'] as num?)?.toDouble() ?? 0.0,
      dataInserido: parsedDate,
    );
  }
}