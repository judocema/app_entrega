import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/farmacia.dart';
import '../models/entrega.dart';
import '../models/gasto.dart';

class SupabaseService {
  static SupabaseClient get _c => Supabase.instance.client;

  // Formata DateTime para 'YYYY-MM-DD'
  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ─────────────────────── FARMACIAS ───────────────────────
static Future<List<Farmacia>> getFarmacias() async {
  final res = await _c
      .from('farmacias')
      .select('idfarmacias, nome, valor_entrega, gasolina') // ← ADICIONE gasolina aqui
      .order('nome');
  return (res as List).map((e) => Farmacia.fromJson(e)).toList();
}
  // ─────────────────────── ENTREGAS ───────────────────────

  /// Busca todas as entregas do dia atual
  static Future<List<Entrega>> getEntregasHoje() async {
    final res = await _c
        .from('entregas')
        .select()
        .eq('data', _fmt(DateTime.now()));
    return (res as List).map((e) => Entrega.fromJson(e)).toList();
  }

  /// Insere ou atualiza a entrega do dia para uma farmácia.
  /// Retorna o ID do registro (novo ou existente).
static Future<int?> upsertEntrega({
  required int farmaciaId,
  required int quantidade,
  required DateTime data,
  int? existingId,
}) async {
  String dataStr = _fmt(data);
  print('🔍 upsertEntrega - farmaciaId: $farmaciaId, qtd: $quantidade, data: $dataStr, existingId: $existingId');
  
  try {
    if (quantidade <= 0) {
      // DELETE: tenta pelo ID ou pela chave (data + farmacia)
      if (existingId != null) {
        print('🗑️ Deletando por ID: $existingId');
        await _c.from('entregas').delete().eq('identregas', existingId);
      } else {
        print('🗑️ Deletando por chave (data+farmacia)');
        await _c
            .from('entregas')
            .delete()
            .eq('data', dataStr)
            .eq('farmacias_idfarmacias', farmaciaId);
      }
      return null;
    } else {
      // UPDATE se existe, INSERT se não existe
      if (existingId != null) {
        print('🔄 Atualizando por ID: $existingId');
        await _c
            .from('entregas')
            .update({'quantidade': quantidade})
            .eq('identregas', existingId);
        return existingId;
      } else {
        // Tenta UPDATE primeiro pela chave (data + farmacia)
        print('🔄 Tentando atualizar por chave (data+farmacia)');
        final updated = await _c
            .from('entregas')
            .update({'quantidade': quantidade})
            .eq('data', dataStr)
            .eq('farmacias_idfarmacias', farmaciaId)
            .select('identregas');

        if (updated.isNotEmpty) {
          print('✅ Atualizado: ${updated[0]['identregas']}');
          return updated[0]['identregas'] as int?;
        }

        // Se não atualizou, faz INSERT
        print('➕ Inserindo nova entrega');
        final res = await _c.from('entregas').insert({
          'farmacias_idfarmacias': farmaciaId,
          'quantidade': quantidade,
          'data': dataStr,
        }).select('identregas');

        if (res.isNotEmpty) {
          print('✅ Inserido: ${res[0]['identregas']}');
          return res[0]['identregas'] as int?;
        }
        return null;
      }
    }
  } catch (e) {
    print('❌ ERRO em upsertEntrega: $e');
    rethrow;
  }
}
  /// Inserção manual (pode ser em data diferente de hoje)
static Future<void> insertEntregaManual({
  required int farmaciaId,
  required int quantidade,
  required DateTime data,
}) async {
  print('🔍 DEBUG insertEntregaManual - farmaciaId: $farmaciaId, qtd: $quantidade, data: ${_fmt(data)}');
  
  try {
    final res = await _c.from('entregas').insert({
      'farmacias_idfarmacias': farmaciaId,
      'quantidade': quantidade,
      'data': _fmt(data),
    });
    
    print('✅ Inserção manual bem-sucedida: $res');
  } catch (e) {
    print('❌ ERRO ao inserir entrega manual: $e');
    rethrow;
  }
}

  // ─────────────────────── GASTOS ───────────────────────

  /// Insere gasto com data automática de hoje
static Future<void> insertGasto({
  required String descricao,
  required double valor,
}) async {
  try {
    // Salva apenas a DATA (YYYY-MM-DD), sem hora
    await _c.from('gastos').insert({
      'descricao': descricao,
      'valor': valor,
      'data_inserido': _fmt(DateTime.now()), // Apenas data, sem hora
    });
    print('✅ Gasto inserido com sucesso');
  } catch (e) {
    print('❌ Erro ao inserir gasto: $e');
    rethrow;
  }
}

  /// Busca gastos de hoje para a tela de gastos
  static Future<List<Gasto>> getGastosHoje() async {
    final res = await _c
        .from('gastos')
        .select()
        .eq('data_inserido', _fmt(DateTime.now()))
        .order('idgastos', ascending: false); // ← CORRIGIDO AQUI
    return (res as List).map((e) => Gasto.fromJson(e)).toList();
  }
  /// Deleta um gasto pelo ID
static Future<void> deleteGasto(int idGasto) async {
  try {
    print('🗑️ Deletando gasto ID: $idGasto');
    await _c.from('gastos').delete().eq('idgastos', idGasto);
    print('✅ Gasto deletado com sucesso');
  } catch (e) {
    print('❌ Erro ao deletar gasto: $e');
    rethrow;
  }
}
static Future<List<Gasto>> getGastosUltimos3Meses() async {
  try {
    final tres_meses_atras = DateTime.now().subtract(const Duration(days: 90));
    final dataFormatada = tres_meses_atras.toIso8601String().split('T')[0];

    print('📊 Buscando gastos dos últimos 3 meses (desde $dataFormatada)');

    final response = await _c
        .from('gastos')
        .select('*')
        .gte('data_inserido', dataFormatada) // ← Use 'data_inserido' (coluna correta)
        .order('data_inserido', ascending: false); // Mais recentes primeiro

    return (response as List)
        .map((item) => Gasto.fromJson(item as Map<String, dynamic>)) // ← Use fromJson
        .toList();
  } catch (e) {
    print('❌ Erro ao buscar gastos dos últimos 3 meses: $e');
    rethrow;
  }
}

  // ─────────────────────── RELATÓRIO ───────────────────────

  /// Retorna entregas e gastos para o período e farmácias selecionadas.
  /// Se [farmaciaIds] for vazio, traz todas as farmácias.
  static Future<Map<String, dynamic>> getRelatorio({
    required List<int> farmaciaIds,
    required DateTime dataInicio,
    required DateTime dataFim,
  }) async {
    // Entregas com JOIN nas farmacias
    var entregasQ = _c
        .from('entregas')
        .select('quantidade, data, farmacias_idfarmacias, farmacias(idfarmacias, nome, valor_entrega)')
        .gte('data', _fmt(dataInicio))
        .lte('data', _fmt(dataFim));

    if (farmaciaIds.isNotEmpty) {
      entregasQ = entregasQ.inFilter('farmacias_idfarmacias', farmaciaIds); // ← CORRIGIDO AQUI
    }

    final entregas = await entregasQ;

    // Gastos no mesmo período
    final gastos = await _c
        .from('gastos')
        .select('descricao, valor, data_inserido')
        .gte('data_inserido', _fmt(dataInicio))
        .lte('data_inserido', _fmt(dataFim));

    return {
      'entregas': entregas as List,
      'gastos': gastos as List,
    };
  }
}

