import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';

import '../../../src/colors/colors.dart';
import 'package:apptaxis/models/travel_history_index.dart';
import '../historial_viajes_controller/historial_viajes_controller.dart';

class HistorialViajesPage extends StatefulWidget {
  const HistorialViajesPage({Key? key}) : super(key: key);

  @override
  State<HistorialViajesPage> createState() => _HistorialViajesPageState();
}

class _HistorialViajesPageState extends State<HistorialViajesPage> {
  late HistorialViajesController _controller;

  // ✅ Paginación
  final ScrollController _scroll = ScrollController();
  List<TravelHistoryIndex> _items = [];
  DocumentSnapshot? _lastDoc;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  // ✅ Filtro mes/año
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  String get _selectedYearMonth =>
      '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}';

  bool _isWeek = false; // ✅ false = mes, true = semana

  @override
  void initState() {
    super.initState();
    _controller = HistorialViajesController();

    SchedulerBinding.instance.addPostFrameCallback((_) async {
      await _controller.init(context, refresh);

      await _loadFirstPage();

      _scroll.addListener(() {
        final nearBottom =
            _scroll.position.pixels >= _scroll.position.maxScrollExtent - 200;
        if (nearBottom) _loadMore();
      });
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _controller.key,
      backgroundColor: const Color(0xFFF4F5F7),

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 70,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Material(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: negro,
                    size: 23,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Mis viajes',
                style: TextStyle(
                  color: negro,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: secundary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.asset(
                'assets/logo_metax_combinado.png',
                height: 22,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),

      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 0),
              child: Text(
                'Historial de viajes',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: negro,
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(18, 5, 18, 14),
              child: Text(
                'Consulta tus recorridos anteriores.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
            ),

            _periodHeader(),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _botonHistorial(
                      icono: Icons.tune_rounded,
                      titulo: 'Filtros',
                      onTap: _openFiltersSheet,
                      destacado: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _botonHistorial(
                      icono: Icons.insights_rounded,
                      titulo: 'Resumen',
                      onTap: _loading ? null : _openSummarySheet,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _loading
                  ? const Center(
                child: CircularProgressIndicator(
                  color: gris,
                ),
              )
                  : _error != null
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No pudimos cargar tus viajes.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadFirstPage,
                child: ListView.builder(
                  controller: _scroll,
                  physics:
                  const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    18, 8, 18, 20,
                  ),
                  itemCount: _items.isEmpty
                      ? 1
                      : _items.length + 1,
                  itemBuilder: (_, index) {
                    if (_items.isEmpty) {
                      return Padding(
                        padding:
                        const EdgeInsets.all(30),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration:
                              const BoxDecoration(
                                color: Color(0xFFFFF6D5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history_rounded,
                                size: 38,
                                color: negro,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Aún no hay viajes',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight:
                                FontWeight.w800,
                                color: negro,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isWeek
                                  ? 'No tienes viajes registrados esta semana.'
                                  : 'No tienes viajes registrados en este mes.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (index == _items.length) {
                      if (!_hasMore) {
                        return const Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(
                            child: Text(
                              'Has llegado al final',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black38,
                              ),
                            ),
                          ),
                        );
                      }

                      return _loadingMore
                          ? const Padding(
                        padding:
                        EdgeInsets.all(16),
                        child: Center(
                          child:
                          CircularProgressIndicator(
                            color: gris,
                          ),
                        ),
                      )
                          : const SizedBox.shrink();
                    }

                    final item = _items[index];

                    final fechaFormateada =
                    DateFormat(
                      'dd MMM yyyy · hh:mm a',
                      'es_CO',
                    ).format(
                      item.finalViaje.toDate(),
                    );

                    return _historyCard(
                      destino: item.to,
                      fechaViaje: fechaFormateada,
                      travelId: item.travelHistoryId,
                      numeroViaje: item.numeroViaje,
                      tarifaDescuento:
                      item.tarifaDescuento,
                      totalClientePaga:
                      item.totalClientePaga,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botonHistorial({
    required IconData icono,
    required String titulo,
    required VoidCallback? onTap,
    bool destacado = false,
  }) {
    return Material(
      color: destacado
          ? const Color(0xFFFFF6D5)
          : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 14,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icono,
                size: 20,
                color: negro,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: negro,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _periodHeader() {
    final now = DateTime.now();

    final startWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(
      Duration(days: now.weekday - 1),
    );

    final endWeek =
    startWeek.add(const Duration(days: 6));

    final monthName = DateFormat('MMMM', 'es_CO')
        .format(DateTime(_selectedYear, _selectedMonth));

    final monthTitle =
        '${monthName[0].toUpperCase()}'
        '${monthName.substring(1)} $_selectedYear';

    final dateFormat = DateFormat('d MMM yyyy', 'es_CO');

    final weekTitle =
        '${dateFormat.format(startWeek)} - '
        '${dateFormat.format(endWeek)}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _openFiltersSheet,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6D5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    color: negro,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isWeek
                            ? 'ESTA SEMANA'
                            : 'PERÍODO SELECCIONADO',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Colors.black45,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _isWeek ? weekTitle : monthTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: negro,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: negro,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  void _openFiltersSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      const SizedBox(height: 8),

                      const Text(
                        'Filtros',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 12),

                      /// ✅ Switch único: Esta semana
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Esta semana',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Switch(
                            value: _isWeek,
                            onChanged: (v) async {
                              setModalState(() {});
                              setState(() {
                                _isWeek = v;
                              });

                              await _loadFirstPage();
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      /// ✅ Mes/Año solo si NO es semana
                      if (!_isWeek) _monthYearSelectorSheet(setModalState),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final now = DateTime.now();
                                setState(() {
                                  _isWeek = false;
                                  _selectedYear = now.year;
                                  _selectedMonth = now.month;
                                });

                                Navigator.pop(context);
                                await _loadFirstPage();
                              },
                              child: const Text('Restablecer'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Listo'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      /// ✅ Botón resumen anual
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Ver resumen del año'),
                          onPressed: () {
                            Navigator.pop(context);
                            _openYearSummarySheet();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }


  void _openYearSummarySheet() {
    final year = _selectedYear;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _sheetHandle(),
                const SizedBox(height: 10),

                Text(
                  'Resumen $year',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 12),

                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _controller.getYearMonthlySummary(year),
                  builder: (context, snapshot) {

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator(color: gris),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('Error: ${snapshot.error}'),
                      );
                    }

                    final data = snapshot.data ?? [];

                    if (data.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Aún no hay datos para este año.'),
                      );
                    }

                    final money = NumberFormat.currency(
                      locale: 'es_CO',
                      symbol: '\$ ',
                      decimalDigits: 0,
                      name: '',
                      customPattern: '\u00A4#,##0',
                    );

                    return Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: data.length,
                        separatorBuilder: (_, __) =>
                        const Divider(height: 1),

                        itemBuilder: (_, i) {
                          final m = data[i];
                          final yearMonth = m['yearMonth'] as String;
                          final month = m['month'] as int;
                          final totalTrips = (m['totalTrips'] ?? 0) as int;
                          final totalAmount = (m['totalAmount'] ?? 0) as num;

                          final monthName = DateFormat(
                            'MMMM',
                            'es_CO',
                          ).format(DateTime(year, month, 1));

                          return ListTile(
                            title: Text(
                              '${monthName[0].toUpperCase()}${monthName.substring(1)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            subtitle: Text('Viajes: $totalTrips'),

                            trailing: Text(
                              money.format(totalAmount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            onTap: () async {

                              final parts = yearMonth.split('-');
                              final y = int.parse(parts[0]);
                              final mo = int.parse(parts[1]);

                              setState(() {
                                _selectedYear = y;
                                _selectedMonth = mo;
                              });

                              Navigator.pop(context);
                              await _loadFirstPage();
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }


  void _openSummarySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 8),

                const Text(
                  'Resumen',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 12),

                _monthSummary(),

                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 44,
        height: 5,
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(100),
        ),
      ),
    );
  }


  Widget _monthSummary() {
    if (_items.isEmpty) return const SizedBox.shrink();

    final totalViajes = _items.length;
    final total = _items.fold<double>(
      0.0, (sum, x) => sum + x.totalClientePaga,
    );

    final formatter = NumberFormat.currency(
      locale: 'es_CO',
      symbol: '\$ ',
      decimalDigits: 0,
      name: '',
      customPattern: '\u00A4#,##0',
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: grisMedio, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              children: [
                const TextSpan(text: 'Viajes realizados: '),
                TextSpan(
                  text: '$totalViajes',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              children: [
                const TextSpan(text: 'Total de pagos: '),
                TextSpan(
                  text: formatter.format(total),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }

  // ✅ selector mes/año
  Widget _monthYearSelectorSheet(void Function(void Function()) setModalState) {
    final years = List.generate(6, (i) => DateTime.now().year - i);
    final months = List.generate(12, (i) => i + 1);

    String monthLabel(int m) =>
        DateFormat('MMMM', 'es_CO').format(DateTime(2026, m, 1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          value: _selectedMonth,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Mes',
            isDense: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: months
              .map((m) => DropdownMenuItem(
            value: m,
            child: Text(
              monthLabel(m),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ))
              .toList(),
          onChanged: _isWeek
              ? null
              : (v) async {
            if (v == null) return;

            // ✅ refresca el sheet y el state
            setModalState(() {});
            setState(() {
              _selectedMonth = v;
            });

            // ✅ recarga de una vez (sin Aplicar)
            await _loadFirstPage();
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: _selectedYear,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Año',
            isDense: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: years
              .map((y) => DropdownMenuItem(
            value: y,
            child: Text(y.toString()),
          ))
              .toList(),
          onChanged: _isWeek
              ? null
              : (v) async {
            if (v == null) return;

            setModalState(() {});
            setState(() {
              _selectedYear = v;
            });

            await _loadFirstPage();
          },
        ),
      ],
    );
  }


  // ✅ carga primera página según el mes/año seleccionado
  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final res = _isWeek
          ? await _controller.getPaginatedThisWeek(lastDoc: null, limit: 20)
          : await _controller.getPaginated(
        yearMonth: _selectedYearMonth,
        lastDoc: null,
        limit: 20,
      );

      setState(() {
        _items = (res['items'] as List<TravelHistoryIndex>);
        _lastDoc = (res['lastDoc'] as DocumentSnapshot?);
        _hasMore = (res['hasMore'] as bool);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  // ✅ cargar más
  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _lastDoc == null) return;

    setState(() => _loadingMore = true);

    try {
      final res = _isWeek
          ? await _controller.getPaginatedThisWeek(lastDoc: _lastDoc, limit: 20)
          : await _controller.getPaginated(
        yearMonth: _selectedYearMonth,
        lastDoc: _lastDoc,
        limit: 20,
      );

      setState(() {
        _items.addAll(res['items'] as List<TravelHistoryIndex>);
        _lastDoc = (res['lastDoc'] as DocumentSnapshot?);
        _hasMore = (res['hasMore'] as bool);
      });
    } catch (_) {
      // opcional
    } finally {
      setState(() => _loadingMore = false);
    }
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  // ✅ card con borrar (ocultar)
  Widget _historyCard({
    required String destino,
    required String fechaViaje,
    required double tarifaDescuento,
    required double totalClientePaga,
    required String travelId,
    required String numeroViaje,
  }) {
    final formatter = NumberFormat.currency(
      locale: 'es_CO',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '¤#,##0',
    );

    final tienePromo = tarifaDescuento > 0;
    final esGratis = totalClientePaga <= 0;

    final colorTarifa = tienePromo || esGratis
        ? const Color(0xFF20753B)
        : negro;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () =>
              _controller.goToDetailHistory(travelId),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              14, 8, 14, 14,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'VIAJE N.º $numeroViaje',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: Colors.black45,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Eliminar del historial',
                      onPressed: () =>
                          _confirmarEliminar(travelId),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 21,
                        color: Colors.black38,
                      ),
                    ),
                  ],
                ),

                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6D5),
                        borderRadius:
                        BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFFD6A800),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            destino,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: negro,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            fechaViaje,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.black38,
                      size: 23,
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(
                  height: 1,
                  color: Color(0xFFEEEEEE),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          if (tienePromo)
                            const Row(
                              children: [
                                Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 14,
                                  color: Color(0xFF20753B),
                                ),
                                SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Viaje con promoción',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight:
                                      FontWeight.w600,
                                      color:
                                      Color(0xFF20753B),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            const Text(
                              'Total pagado',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),

                          const SizedBox(height: 4),

                          Text(
                            esGratis
                                ? 'Gratis'
                                : formatter.format(
                              totalClientePaga,
                            ),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              color: colorTarifa,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Ver detalle',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Future<void> _confirmarEliminar(String travelId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar viaje', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: const Text(
          'Este viaje se eliminará solo de tu historial.\n\n'
              'No afecta el registro general.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
            const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _controller.hideFromMyHistory(travelId);
      await _loadFirstPage();
    }
  }
}
