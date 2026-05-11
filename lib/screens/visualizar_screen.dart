import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import '../models/farmacia.dart';

const Color kPrimaryDark = Color(0xFF005A58);
const Color kPillBg = Color(0xFFC4E8E2);
const Color kBgColor = Color(0xFFF7F9F9);

class VisualizarScreen extends StatefulWidget {
  const VisualizarScreen({super.key});

  @override
  State<VisualizarScreen> createState() => _VisualizarScreenState();
}

class _VisualizarScreenState extends State<VisualizarScreen> {
  bool _isLoading = false;
  bool _datosCarregados = false;

  List<Farmacia> _todasFarmacias = [];
  List<Farmacia> _farmaciasSelecionadas = [];

  String _filtroPeriodo = 'Este Mês';
  DateTimeRange _dataRange = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month, 1),
    end: DateTime.now(),
  );

  List<_CardRelatorio> _cards = [];
  double _totalGastos = 0.0;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);
    try {
      _todasFarmacias = await SupabaseService.getFarmacias();
      _farmaciasSelecionadas = List.from(_todasFarmacias);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('❌ Erro ao carregar dados: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _carregarRelatorio() async {
    setState(() => _isLoading = true);
    try {
      final List<int> idsSelecionados = _farmaciasSelecionadas
          .map((f) => f.id)
          .toList();

      final dados = await SupabaseService.getRelatorio(
        farmaciaIds: idsSelecionados,
        dataInicio: _dataRange.start,
        dataFim: _dataRange.end,
      );

      final List entregasRaw = dados['entregas'] ?? [];
      final List gastosRaw = dados['gastos'] ?? [];

      _processarDados(entregasRaw, gastosRaw);

 setState(() => _datosCarregados = true);
    } catch (e) {
      if (mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('❌ Erro ao buscar relatório: $e'),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

 void _processarDados(List entregasRaw, List gastosRaw) {

  
  for (var e in entregasRaw) {

  }

  double totalGastos = 0.0;
  for (var g in gastosRaw) {
    double valor = (g['valor'] as num).toDouble();
    totalGastos += valor;
  }

  Map<String, Map<int, int>> entregasPorDiaFarmacia = {};

  for (var e in entregasRaw) {
    String dataStr = e['data'].toString().substring(0, 10);
    int idFarmacia = e['farmacias_idfarmacias'] ?? 0;
    int qtd = e['quantidade'] ?? 0;

    var farm = e['farmacias'];
    if (farm == null) continue;

    entregasPorDiaFarmacia.putIfAbsent(dataStr, () => {});

    if (entregasPorDiaFarmacia[dataStr]!.containsKey(idFarmacia)) {
      entregasPorDiaFarmacia[dataStr]![idFarmacia] =
          entregasPorDiaFarmacia[dataStr]![idFarmacia]! + qtd;
    } else {
      entregasPorDiaFarmacia[dataStr]![idFarmacia] = qtd;
    }
  }



  Map<int, Farmacia> farmaciaMap = {};
  for (var farm in _farmaciasSelecionadas) {
    farmaciaMap[farm.id] = farm;
  }

  List<DateTime> datasPeriodo = [];
  DateTime current = _dataRange.start;
  while (current.isBefore(_dataRange.end) ||
      current.isAtSameMomentAs(_dataRange.end)) {
    datasPeriodo.add(current);
    current = current.add(const Duration(days: 1));
  }


  List<_CardRelatorio> cards = [];

  // 🔥 APENAS RESUMO DO PERÍODO (removido DIA_COMBINADO e DIA_FARMACIA)
  if (datasPeriodo.length > 1) {
    double receitaTotal = 0.0;
    double gasolinaTotal = 0.0;
    int qtdTotalEntregas = 0;

    for (var dataStr in entregasPorDiaFarmacia.keys) {
      for (var idFarmacia in entregasPorDiaFarmacia[dataStr]!.keys) {
        int qtdTotal = entregasPorDiaFarmacia[dataStr]![idFarmacia] ?? 0;
        qtdTotalEntregas += qtdTotal;
        Farmacia? farm = farmaciaMap[idFarmacia];
        if (farm != null) {
          receitaTotal += qtdTotal * farm.valorEntrega;
          gasolinaTotal += farm.gasolina;
        }
      }
    }

    double lucroTotal = receitaTotal + gasolinaTotal - totalGastos;

    cards.add(
      _CardRelatorio(
        tipo: 'RESUMO',
        dataInicio: _dataRange.start,
        dataFim: _dataRange.end,
        farmacias: _farmaciasSelecionadas,
        receita: receitaTotal,
        gasolina: gasolinaTotal,
        gastos: totalGastos,
        lucro: lucroTotal,
        quantidade: qtdTotalEntregas,
      ),
    );
  } else if (datasPeriodo.length == 1) {
    // 🔥 NOVO: Para um dia único, também mostra o resumo
    double receitaTotal = 0.0;
    double gasolinaTotal = 0.0;
    int qtdTotalEntregas = 0;

    for (var dataStr in entregasPorDiaFarmacia.keys) {
      for (var idFarmacia in entregasPorDiaFarmacia[dataStr]!.keys) {
        int qtdTotal = entregasPorDiaFarmacia[dataStr]![idFarmacia] ?? 0;
        qtdTotalEntregas += qtdTotal;
        Farmacia? farm = farmaciaMap[idFarmacia];
        if (farm != null) {
          receitaTotal += qtdTotal * farm.valorEntrega;
          gasolinaTotal += farm.gasolina;
        }
      }
    }

    double lucroTotal = receitaTotal + gasolinaTotal - totalGastos;

    cards.add(
      _CardRelatorio(
        tipo: 'RESUMO',
        dataInicio: _dataRange.start,
        dataFim: _dataRange.end,
        farmacias: _farmaciasSelecionadas,
        receita: receitaTotal,
        gasolina: gasolinaTotal,
        gastos: totalGastos,
        lucro: lucroTotal,
        quantidade: qtdTotalEntregas,
      ),
    );
  }

  setState(() {
    _cards = cards;
    _totalGastos = totalGastos;
  });
}

  void _abrirFiltroFarmacias() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            bool todasSelecionadas =
                _farmaciasSelecionadas.length == _todasFarmacias.length;

            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text(
                'Filtrar Farmácias',
                style: TextStyle(color: kPrimaryDark),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    CheckboxListTile(
                      title: const Text(
                        'Todas as Unidades',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      activeColor: kPrimaryDark,
                      value: todasSelecionadas,
                      onChanged: (bool? value) {
                        setDialogState(() {
                          if (value == true) {
                            _farmaciasSelecionadas = List.from(_todasFarmacias);
                          } else {
                            _farmaciasSelecionadas.clear();
                          }
                        });
                      },
                    ),
                    const Divider(),
                    ..._todasFarmacias.map((farmacia) {
                      bool isSelected = _farmaciasSelecionadas.any(
                        (f) => f.id == farmacia.id,
                      );
                      return CheckboxListTile(
                        title: Text(farmacia.nome),
                        activeColor: kPrimaryDark,
                        value: isSelected,
                        onChanged: (bool? value) {
                          setDialogState(() {
                            if (value == true) {
                              _farmaciasSelecionadas.add(farmacia);
                            } else {
                              _farmaciasSelecionadas.removeWhere(
                                (f) => f.id == farmacia.id,
                              );
                            }
                          });
                        },
                      );
                    }).toList(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryDark,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'OK',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

 void _abrirFiltroData() {
  showModalBottomSheet(
    context: context,
    builder: (_) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          title: const Text('Hoje'),
          onTap: () {
            Navigator.pop(context);
            DateTime hoje = DateTime.now();
            setState(() {
              _filtroPeriodo = 'Hoje';
              _dataRange = DateTimeRange(start: hoje, end: hoje);
            });
            _carregarRelatorio(); // ← ADICIONE ISSO
          },
        ),
        ListTile(
          title: const Text('Esta Semana'),
          onTap: () {
            Navigator.pop(context);
            DateTime hoje = DateTime.now();
            DateTime start = hoje.subtract(Duration(days: hoje.weekday % 7));
            setState(() {
              _filtroPeriodo = 'Esta Semana';
              _dataRange = DateTimeRange(start: start, end: hoje);
            });
            _carregarRelatorio(); // ← ADICIONE ISSO
          },
        ),
        ListTile(
          title: const Text('Este Mês'),
          onTap: () {
            Navigator.pop(context);
            DateTime hoje = DateTime.now();
            DateTime start = DateTime(hoje.year, hoje.month, 1);
            setState(() {
              _filtroPeriodo = 'Este Mês';
              _dataRange = DateTimeRange(start: start, end: hoje);
            });
            _carregarRelatorio(); // ← ADICIONE ISSO
          },
        ),
        ListTile(
          title: const Text('Dia Manual'),
          onTap: () async {
            Navigator.pop(context);
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: kPrimaryDark,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() {
                _filtroPeriodo = 'Dia Manual';
                _dataRange = DateTimeRange(start: picked, end: picked);
              });
              _carregarRelatorio(); // ← ADICIONE ISSO
            }
          },
        ),
        ListTile(
          title: const Text('Personalizado'),
          onTap: () async {
            Navigator.pop(context);
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              initialDateRange: _dataRange,
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: kPrimaryDark,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() {
                _filtroPeriodo = 'Personalizado';
                _dataRange = picked;
              });
              _carregarRelatorio(); // ← ADICIONE ISSO
            }
          },
        ),
      ],
    ),
  );
}
@override
Widget build(BuildContext context) {
  String nomeFiltroFarmacia = 'Todas as Unidades';
  if (_farmaciasSelecionadas.isEmpty) {
    nomeFiltroFarmacia = 'Nenhuma Selecionada';
  } else if (_farmaciasSelecionadas.length < _todasFarmacias.length) {
    nomeFiltroFarmacia = '${_farmaciasSelecionadas.length} Unidade(s)';
  }

  String periodoExibicao = _filtroPeriodo;
  if (_filtroPeriodo == 'Personalizado' || _filtroPeriodo == 'Dia Manual') {
    if (_dataRange.start == _dataRange.end) {
      periodoExibicao =
          DateFormat('dd/MM/yyyy').format(_dataRange.start);
    } else {
      periodoExibicao =
          '${DateFormat('dd/MM/yy').format(_dataRange.start)} a ${DateFormat('dd/MM/yy').format(_dataRange.end)}';
    }
  }

  return Scaffold(
    backgroundColor: kBgColor,
    body: SafeArea(
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 400,
              floating: true,
              snap: true,
              elevation: 0,
              backgroundColor: kBgColor,
              flexibleSpace: FlexibleSpaceBar(
                background: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Relatórios',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: kPrimaryDark),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Visualize seu desempenho e ganhos detalhados.',
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 20),
                      _buildFiltroDropdown(
                        label: 'FARMÁCIA',
                        icone: Icons.storefront,
                        valorText: nomeFiltroFarmacia,
                        onTap: _abrirFiltroFarmacias,
                      ),
                      const SizedBox(height: 12),
                      _buildFiltroDropdown(
                        label: 'PERÍODO',
                        icone: Icons.calendar_today,
                        valorText: periodoExibicao,
                        onTap: _abrirFiltroData,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _carregarRelatorio,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimaryDark,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.search, color: Colors.white, size: 18),
                          label: const Text(
                            'FILTRAR',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_datosCarregados) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'RELATÓRIOS',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade600,
                                  letterSpacing: 1.2),
                            ),
                            Text(
                              '${_cards.length} Relatório(s)',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: kPrimaryDark),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ];
        },
        body: !_datosCarregados
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.filter_list,
                        size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text(
                      'Clique em "FILTRAR RELATÓRIO"\npara visualizar os dados.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            : _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: kPrimaryDark))
                : _cards.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined,
                                size: 64,
                                color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text(
                              'Nenhum dado encontrado\nno período selecionado.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        itemCount: _cards.length,
                        itemBuilder: (context, index) {
                          return _buildCard(_cards[index]);
                        },
                      ),
      ),
    ),
  );
}

  Widget _buildFiltroDropdown({
    required String label,
    required IconData icone,
    required String valorText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, size: 14, color: kPrimaryDark),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: kPrimaryDark,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    valorText,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(_CardRelatorio card) {
    String titulo = '';
    String subtitulo = '';
    int totalEntregas = 0;

    if (card.tipo == 'RESUMO') {
      titulo = 'RESUMO DO PERÍODO';
      subtitulo =
          '${DateFormat('dd/MM').format(card.dataInicio)} a ${DateFormat('dd/MM').format(card.dataFim)}';
      totalEntregas = card.quantidade;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kPrimaryDark.withOpacity(0.2), width: 2),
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
          // TÍTULO E SUBTÍTULO
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: kPrimaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitulo,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 📦 QUANTIDADE DE ENTREGAS
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_shipping,
                  color: Colors.blue.shade700,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Entregas: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
                Text(
                  totalEntregas.toString(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // LINHA 1: VALOR ENTREGAS, GASOLINA, GASTOS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildColunaValor('VALOR\nENTREGAS', card.receita, kPrimaryDark),
              _buildColunaValor(
                'GASOLINA',
                card.gasolina,
                Colors.orange.shade700,
              ),
              _buildColunaValor('GASTOS', card.gastos, Colors.red.shade700),
            ],
          ),
          const SizedBox(height: 20),

          // LINHA 2: LUCRO (DESTAQUE MAIOR)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card.lucro >= 0
                  ? Colors.green.shade50
                  : Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: card.lucro >= 0
                    ? Colors.green.shade300
                    : Colors.red.shade300,
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'LUCRO TOTAL',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  'R\$ ${card.lucro.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: card.lucro >= 0
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

Widget _buildColunaValor(String label, double valor, Color cor) {
  return Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade500,
              letterSpacing: 0.5),
        ),
        const SizedBox(height: 6),
        Text(
          'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.bold, color: cor),
        ),
      ],
    ),
  );
}
}

class _CardRelatorio {
  final String tipo;
  final DateTime dataInicio;
  final DateTime dataFim;
  final List<Farmacia> farmacias;
  final double receita;
  final double gasolina;
  final double gastos;
  final double lucro;
  final int quantidade;

  _CardRelatorio({
    required this.tipo,
    required this.dataInicio,
    required this.dataFim,
    required this.farmacias,
    required this.receita,
    required this.gasolina,
    required this.gastos,
    required this.lucro,
    this.quantidade = 0,
  });
}
