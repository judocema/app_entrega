import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/gasto.dart';
import 'package:intl/intl.dart';

const Color kPrimaryDark = Color(0xFF005A58);
const Color kPillBg = Color(0xFFC4E8E2);
const Color kBgColor = Color(0xFFF7F9F9);
const Color kInputBg = Color(0xFFEFEFEF);

class GastosScreen extends StatefulWidget {
  const GastosScreen({super.key});

  @override
  State<GastosScreen> createState() => _GastosScreenState();
}

class _GastosScreenState extends State<GastosScreen> {
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();

  List<Gasto> _gastosHoje = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadGastos();
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    super.dispose();
  }
Future<void> _loadGastos() async {
  setState(() => _isLoading = true);
  try {
    // 🔥 Busca gastos dos últimos 3 meses em vez de só hoje
    final gastos = await SupabaseService.getGastosUltimos3Meses();
    setState(() {
      _gastosHoje = gastos;
    });
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Erro ao carregar gastos: $e')),
      );
    }
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}
  Future<void> _confirmarDeletarGasto(Gasto gasto) async {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Deletar Gasto?',
          style: TextStyle(color: kPrimaryDark)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tem certeza que deseja deletar?',
              style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gasto.descricao,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'R\$ ${gasto.valor.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: kPrimaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () async {
            Navigator.pop(context);
            await _deletarGasto(gasto);
          },
          child: const Text('Deletar',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

Future<void> _deletarGasto(Gasto gasto) async {
  try {
    if (gasto.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Erro: ID do gasto não encontrado')),
      );
      return;
    }

    setState(() => _isLoading = true);

    await SupabaseService.deleteGasto(gasto.id!);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Gasto deletado com sucesso!')),
      );
    }

    await _loadGastos();
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Erro ao deletar: $e')),
      );
    }
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}

  Future<void> _salvarGasto() async {
    if (_descricaoController.text.isEmpty || _valorController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Preencha a descrição e o valor!')),
      );
      return;
    }

    String valorString = _valorController.text.replaceAll(',', '.');
    final valor = double.tryParse(valorString);

    if (valor == null || valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Insira um valor numérico válido.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await SupabaseService.insertGasto(
        descricao: _descricaoController.text,
        valor: valor,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Gasto registrado com sucesso!')),
        );
      }

      _descricaoController.clear();
      _valorController.clear();

      await _loadGastos();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Erro ao registrar gasto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

double get _totalDoDia {
  // Filtra só gastos de hoje
  final hoje = DateTime.now();
  final gastosHoje = _gastosHoje.where((gasto) {
    final dataGasto = DateTime(
      gasto.displayTime.year,
      gasto.displayTime.month,
      gasto.displayTime.day,
    );
    final dataAtual = DateTime(hoje.year, hoje.month, hoje.day);
    return dataGasto == dataAtual;
  }).toList();
  
  return gastosHoje.fold(0.0, (soma, gasto) => soma + gasto.valor);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: kPrimaryDark))
            : ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                children: [
                  // ================= CABEÇALHO =================
                  const Text(
                    'Novo Gasto',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: kPrimaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Registre suas despesas operacionais com precisão.',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),

                  // ================= CARD DO FORMULÁRIO =================
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('DESCRIÇÃO'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _descricaoController,
                          hint: 'Ex: Combustível ou Pedágio',
                        ),
                        const SizedBox(height: 16),
                        _buildLabel('VALOR'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _valorController,
                          hint: '0,00',
                          prefix: 'R\$ ',
                          inputType: const TextInputType.numberWithOptions(
                              decimal: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ================= CARD RESUMO DO DIA =================
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: kPillBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: kPrimaryDark,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TOTAL DO DIA',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: kPrimaryDark.withOpacity(0.7),
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                'R\$ ${_totalDoDia.toStringAsFixed(2).replaceAll('.', ',')}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: kPrimaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                     Column(
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    Text(
      'REGISTROS HOJE', // ← MUDADO
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: kPrimaryDark.withOpacity(0.7),
        letterSpacing: 1.2,
      ),
    ),
    Text(
      _gastosHoje
          .where((g) {
            final hoje = DateTime.now();
            final dataGasto = DateTime(
              g.displayTime.year,
              g.displayTime.month,
              g.displayTime.day,
            );
            final dataAtual = DateTime(hoje.year, hoje.month, hoje.day);
            return dataGasto == dataAtual;
          })
          .length
          .toString()
          .padLeft(2, '0'),
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: kPrimaryDark,
      ),
    ),
  ],
)
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ================= BOTÃO CONFIRMAR =================
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _salvarGasto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 0,
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle, color: Colors.white),
                      label: Text(
                        _isSaving ? 'Salvando...' : 'Confirmar Gasto',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ================= ÚLTIMOS LANÇAMENTOS =================
                  if (_gastosHoje.isNotEmpty) ...[
                    _buildLabel('ÚLTIMOS LANÇAMENTOS'),
                    const SizedBox(height: 16),
                    ..._gastosHoje.map((gasto) => _buildLancamentoCard(gasto)),
                  ] else ...[
                    Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined,
                              size: 48, color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            'Nenhum gasto registrado hoje.',
                            style: TextStyle(
                                fontSize: 14, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: Colors.grey.shade600,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    String? prefix,
    TextInputType inputType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: inputType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400),
        prefixText: prefix,
        prefixStyle: const TextStyle(
            color: kPrimaryDark, fontWeight: FontWeight.bold, fontSize: 16),
        filled: true,
        fillColor: kInputBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

Widget _buildLancamentoCard(Gasto gasto) {
  IconData icone = Icons.receipt_long;
  Color corIcone = Colors.grey.shade700;

  final descricao = gasto.descricao.toLowerCase();

  if (descricao.contains('combustível') || descricao.contains('gasolina')) {
    icone = Icons.local_gas_station;
    corIcone = Colors.orange.shade700;
  } else if (descricao.contains('pedágio')) {
    icone = Icons.toll;
    corIcone = Colors.blue.shade700;
  } else if (descricao.contains('bebida') || 
             descricao.contains('cachaça') || 
             descricao.contains('cerveja') ||
             descricao.contains('refrigerante') ||
             descricao.contains('suco')) {
    icone = Icons.local_bar;
    corIcone = Colors.red.shade700;
  } else if (descricao.contains('moto') || 
             descricao.contains('motoboy') ||
             descricao.contains('motocicleta')) {
    icone = Icons.two_wheeler;
    corIcone = Colors.purple.shade700;
  } else if (descricao.contains('almoço') || 
             descricao.contains('comida') ||
             descricao.contains('refeição') ||
             descricao.contains('lanche')) {
    icone = Icons.restaurant;
    corIcone = Colors.green.shade700;
  } else if (descricao.contains('hotel') || 
             descricao.contains('hospedagem') ||
             descricao.contains('motel')) {
    icone = Icons.hotel;
    corIcone = Colors.indigo.shade700;
  } else if (descricao.contains('táxi') || 
             descricao.contains('uber') ||
             descricao.contains('passagem')) {
    icone = Icons.directions_car;
    corIcone = Colors.cyan.shade700;
  } else if (descricao.contains('manutençã') || 
             descricao.contains('reparo') ||
             descricao.contains('oficina')) {
    icone = Icons.build;
    corIcone = Colors.amber.shade700;
  } else if (descricao.contains('estacionamento')) {
    icone = Icons.local_parking;
    corIcone = Colors.teal.shade700;
  } else if (descricao.contains('limpeza') || 
             descricao.contains('lavagem')) {
    icone = Icons.local_car_wash;
    corIcone = Colors.lightBlue.shade700;
  }

  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.02),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: corIcone.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icone, color: corIcone, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                gasto.descricao,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                DateFormat("dd/MM/yyyy").format(gasto.displayTime),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
        Text(
          'R\$ ${gasto.valor.toStringAsFixed(2).replaceAll('.', ',')}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: kPrimaryDark,
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: () => _confirmarDeletarGasto(gasto),
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(8),
          tooltip: 'Deletar gasto',
        ),
      ],
    ),
  );
}
}