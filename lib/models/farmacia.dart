class Farmacia {
  final int id;
  final String nome;
  final double valorEntrega;
  final double gasolina;

  Farmacia({
    required this.id,
    required this.nome,
    required this.valorEntrega,
    this.gasolina = 0.0, // Default 0 se não tiver
  });

  factory Farmacia.fromJson(Map<String, dynamic> json) {
    int parsedId = json['idfarmacias'] != null 
        ? json['idfarmacias'] as int 
        : (json['id'] ?? 0) as int;

    double parsedValorEntrega = 0.0;
    if (json['valor_entrega'] != null) {
      parsedValorEntrega = double.tryParse(json['valor_entrega'].toString()) ?? 0.0;
    }

    double parsedGasolina = 0.0;
    if (json['gasolina'] != null) {
      parsedGasolina = double.tryParse(json['gasolina'].toString()) ?? 0.0;
    }

    return Farmacia(
      id: parsedId,
      nome: json['nome'] ?? 'Sem nome',
      valorEntrega: parsedValorEntrega,
      gasolina: parsedGasolina, // ← Certifique-se que está aqui
    );
  }
}