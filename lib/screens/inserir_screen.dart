import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/farmacia.dart';
import '../models/entrega.dart';
import '../services/supabase_service.dart';

const Color kPrimaryDark = Color(0xFF005A58);
const Color kPillBg = Color(0xFFC4E8E2);
const Color kBgColor = Color(0xFFF7F9F9);
const Color kCardFormBg = Color(0xFFF0F3F4);

class InserirScreen extends StatefulWidget {
  const InserirScreen({super.key});

  @override
  State<InserirScreen> createState() => _InserirScreenState();
}

class _InserirScreenState extends State<InserirScreen> {
  List<Farmacia> _farmacias = [];
  List<Entrega> _entregasHoje = [];
  bool _isLoading = true;
  bool _isSaving = false; // ← ADICIONE ESTA LINHA

  Farmacia? _manualSelectedFarmacia;
  final TextEditingController _manualQtdController = TextEditingController();
  final TextEditingController _manualSearchController = TextEditingController();
  DateTime _manualSelectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _manualQtdController.dispose();
    _manualSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final farmacias = await SupabaseService.getFarmacias();
      final entregas = await SupabaseService.getEntregasHoje();
      setState(() {
        _farmacias = farmacias;
        _entregasHoje = entregas;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Erro ao carregar dados: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

Future<void> _atualizarQuantidadeCard(Farmacia farmacia, int delta) async {
  // 🔒 TRAVA: impede múltiplos cliques simultâneos
  if (_isSaving) {
    print('⏳ Operação em andamento, aguarde...');
    return;
  }

  final index = _entregasHoje.indexWhere((e) => e.farmaciaId == farmacia.id);
  final Entrega? entregaExistente = index != -1 ? _entregasHoje[index] : null;

  int qtdAtual = entregaExistente?.quantidade ?? 0;
  int novaQtd = qtdAtual + delta;

  if (novaQtd < 0) return;

  try {
    setState(() => _isSaving = true); // 🔒 TRAVA

    if (novaQtd == 0 && entregaExistente != null) {
      // Atualização otimista - remove da lista
      setState(() {
        _entregasHoje.removeAt(index);
      });
      // Deleta do banco
      await SupabaseService.upsertEntrega(
        farmaciaId: farmacia.id,
        quantidade: 0,
        data: DateTime.now(),
        existingId: entregaExistente.id,
      );
    } else {
      // Atualização otimista
      setState(() {
        if (entregaExistente != null) {
          _entregasHoje[index] = Entrega(
            id: entregaExistente.id,
            farmaciaId: farmacia.id,
            quantidade: novaQtd,
            data: entregaExistente.data,
          );
        } else {
          _entregasHoje.add(Entrega(
            farmaciaId: farmacia.id,
            quantidade: novaQtd,
            data: DateTime.now(),
          ));
        }
      });

      final newId = await SupabaseService.upsertEntrega(
        farmaciaId: farmacia.id,
        quantidade: novaQtd,
        data: DateTime.now(),
        existingId: entregaExistente?.id,
      );

      if (entregaExistente == null && newId != null) {
        final newIndex = _entregasHoje.indexWhere((e) => e.farmaciaId == farmacia.id);
        if (newIndex != -1) {
          setState(() {
            _entregasHoje[newIndex] = Entrega(
              id: newId,
              farmaciaId: farmacia.id,
              quantidade: novaQtd,
              data: DateTime.now(),
            );
          });
        }
      }
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Erro ao salvar: $e')),
      );
    }
    _loadData();
  } finally {
    if (mounted) setState(() => _isSaving = false); // 🔓 DESTRAVA
  }
}

  Future<void> _salvarEntregaManual() async {
    if (_manualSelectedFarmacia == null || _manualQtdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Preencha a farmácia e a quantidade!')),
      );
      return;
    }

    final qtd = int.tryParse(_manualQtdController.text) ?? 0;
    if (qtd <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ A quantidade deve ser maior que zero.')),
      );
      return;
    }

    try {
      await SupabaseService.insertEntregaManual(
        farmaciaId: _manualSelectedFarmacia!.id,
        quantidade: qtd,
        data: _manualSelectedDate,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Registro inserido com sucesso!')),
        );
      }

      // Limpa os campos
      _manualQtdController.clear();
      _manualSearchController.clear();
      setState(() {
        _manualSelectedFarmacia = null;
        _manualSelectedDate = DateTime.now();
      });

      // Recarrega se foi hoje
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Erro ao registrar: $e')),
        );
      }
    }
  }

  Future<void> _selecionarData(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _manualSelectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: kPrimaryDark),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _manualSelectedDate) {
      setState(() => _manualSelectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: kPrimaryDark),
      );
    }

    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const Text(
              'Farmácias',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: kPrimaryDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Atalhos para inserção rápida',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            ..._farmacias.map((farmacia) => _buildFarmaciaCard(farmacia)).toList(),
            const SizedBox(height: 32),
            const Text(
              'Inserir Manualmente',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: kPrimaryDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Preencha os detalhes da entrega',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kCardFormBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('NOME DA FARMÁCIA'),
                  const SizedBox(height: 8),
                  _buildAutocompleteFarmacia(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('QUANTIDADE'),
                            const SizedBox(height: 8),
                            _buildTextField(
                              controller: _manualQtdController,
                              hint: '0',
                              inputType: TextInputType.number,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('DATA'),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => _selecionarData(context),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 15,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                     Expanded( // ← ADICIONE ISSO
                    child: Text(
                      DateFormat('dd/MM/yyyy').format(_manualSelectedDate),
                      style: const TextStyle(fontSize: 14), // ← REDUZIDO de 15 para 14
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                                    const Icon(
                                      Icons.calendar_today,
                                      size: 16,
                                      color: Colors.black87,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _salvarEntregaManual,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.save, color: Colors.white),
                      label: const Text(
                        'Confirmar Registro',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

Widget _buildFarmaciaCard(Farmacia farmacia) {
  final entrega = _entregasHoje.firstWhere(
    (e) => e.farmaciaId == farmacia.id,
    orElse: () => Entrega(
      farmaciaId: farmacia.id,
      quantidade: 0,
      data: DateTime.now(),
    ),
  );
  final qtd = entrega.quantidade;
  final valorTotal = qtd * farmacia.valorEntrega;

  return Container(
    margin: const EdgeInsets.only(bottom: 16),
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
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                farmacia.nome,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: kPillBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'VALOR\nTOTAL',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: kPrimaryDark,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'R\$ ${valorTotal.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: kPrimaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 🔒 CONTAINER COM BOTÕES PROTEGIDOS
        Container(
          decoration: BoxDecoration(
            color: kBgColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              // 🔒 BOTÃO MENOS (desabilita se _isSaving)
              IconButton(
                onPressed: _isSaving ? null : () => _atualizarQuantidadeCard(farmacia, -1),
                icon: const Icon(Icons.remove, color: kPrimaryDark),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  qtd.toString(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              // 🔒 BOTÃO MAIS (desabilita se _isSaving + muda cor)
              IconButton(
                onPressed: _isSaving ? null : () => _atualizarQuantidadeCard(farmacia, 1),
                icon: const Icon(Icons.add, color: Colors.white),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
                style: IconButton.styleFrom(
                  backgroundColor: _isSaving ? Colors.grey.shade400 : kPrimaryDark, // 🔒 COR MUDA
                  shape: const CircleBorder(),
                ),
              ),
            ],
          ),
        ),
      ],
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
    TextInputType inputType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: inputType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildAutocompleteFarmacia() {
    return Autocomplete<Farmacia>(
      displayStringForOption: (Farmacia option) => option.nome,
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return const Iterable<Farmacia>.empty();
        }
        return _farmacias.where((Farmacia f) {
          return f.nome.toLowerCase().contains(textEditingValue.text.toLowerCase());
        });
      },
      onSelected: (Farmacia selection) {
        setState(() => _manualSelectedFarmacia = selection);
      },
      fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
        if (_manualSearchController.text != textEditingController.text) {
          textEditingController.text = _manualSearchController.text;
        }
        textEditingController.addListener(() {
          _manualSearchController.text = textEditingController.text;
        });

        return TextField(
          controller: textEditingController,
          focusNode: focusNode,
          decoration: InputDecoration(
            hintText: 'Ex: Farmácia do Bairro',
            hintStyle: TextStyle(color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
          ),
        );
      },
    );
  }
}