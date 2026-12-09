import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../providers/inventory_provider.dart';
import '../providers/representative_provider.dart';
import '../widgets/transaction_details_sheet.dart';

/// نوع الحركة المعروض في السجل.
enum MovementType { all, inbound, outbound }

/// سجل الحركات الشامل (comprehensive movement log).
///
/// يدمج الوارد والمنصرف في خط زمني واحد (الأحدث أولًا) مع بحث وتصفية حسب
/// النوع والصنف والمندوب والفترة. القراءة فقط من المزوّدات، والضغط على أي
/// حركة يفتح ورقة التفاصيل (وفيها طباعة سند PDF من المرحلة 6).
class MovementLogScreen extends StatefulWidget {
  const MovementLogScreen({super.key, this.embedded = false});

  /// عند `true` يُعرض المحتوى فقط بدون شريط تطبيق خاص.
  final bool embedded;

  @override
  State<MovementLogScreen> createState() => _MovementLogScreenState();
}

class _MovementLogScreenState extends State<MovementLogScreen> {
  final TextEditingController _searchController = TextEditingController();

  MovementType _type = MovementType.all;
  String? _itemCode;
  int? _representativeId;
  DateTimeRange? _range;

  List<InboundTransaction> _inbound = const <InboundTransaction>[];
  List<OutboundTransaction> _outbound = const <OutboundTransaction>[];
  bool _isLoading = true;

  InventoryProvider? _inventory;
  String _signature = '';
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    // لا نحمّل السجل إلا عندما يصبح التبويب ظاهرًا (TickerMode مفعّل)،
    // فلا نُجري قراءات قاعدة بيانات لتبويب مخفي.
    if (!TickerMode.of(context)) {
      return;
    }
    _started = true;

    final InventoryProvider provider = context.read<InventoryProvider>();
    _inventory = provider;
    _signature = _providerSignature(provider);
    provider.addListener(_onInventoryChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _inventory?.removeListener(_onInventoryChanged);
    _searchController.dispose();
    super.dispose();
  }

  /// بصمة الحركات المحمّلة في المزوّد — تتغيّر عند تسجيل حركة أو استعادة نسخة.
  String _providerSignature(InventoryProvider provider) {
    final String inboundFirst = provider.recentInbound.isEmpty
        ? '-'
        : '${provider.recentInbound.first.id}';
    final String outboundFirst = provider.recentOutbound.isEmpty
        ? '-'
        : '${provider.recentOutbound.first.id}';
    return '${provider.recentInbound.length}|$inboundFirst|'
        '${provider.recentOutbound.length}|$outboundFirst';
  }

  void _onInventoryChanged() {
    final InventoryProvider? provider = _inventory;
    if (provider == null || !mounted) {
      return;
    }
    final String signature = _providerSignature(provider);
    if (signature == _signature) {
      return;
    }
    _signature = signature;
    _load();
  }

  Future<void> _load() async {
    final InventoryProvider? provider = _inventory;
    if (provider == null) {
      return;
    }

    setState(() => _isLoading = true);

    final InventoryItem? item = _selectedItem(provider);
    final String query = _searchController.text.trim();
    final DateTime? from =
        _range == null ? null : DateFormatter.startOfDay(_range!.start);
    final DateTime? to =
        _range == null ? null : DateFormatter.endOfDay(_range!.end);

    final List<InboundTransaction> inbound =
        _type == MovementType.outbound
            ? const <InboundTransaction>[]
            : await provider.fetchInboundHistory(
                itemId: item?.id,
                fromDate: from,
                toDate: to,
                searchQuery: query.isEmpty ? null : query,
              );

    final List<OutboundTransaction> outbound =
        _type == MovementType.inbound
            ? const <OutboundTransaction>[]
            : await provider.fetchOutboundHistory(
                itemId: item?.id,
                representativeId: _representativeId,
                fromDate: from,
                toDate: to,
                searchQuery: query.isEmpty ? null : query,
              );

    if (!mounted) {
      return;
    }
    setState(() {
      _inbound = inbound;
      _outbound = outbound;
      _isLoading = false;
    });
  }

  InventoryItem? _selectedItem(InventoryProvider provider) {
    if (_itemCode == null) {
      return null;
    }
    for (final InventoryItem item in provider.items) {
      if (item.code == _itemCode) {
        return item;
      }
    }
    return null;
  }

  /// الخط الزمني الموحّد مرتّبًا من الأحدث إلى الأقدم.
  List<_LogEntry> get _entries {
    final List<_LogEntry> entries = <_LogEntry>[
      for (final InboundTransaction transaction in _inbound)
        _LogEntry.inbound(transaction),
      for (final OutboundTransaction transaction in _outbound)
        _LogEntry.outbound(transaction),
    ];
    entries.sort(
      (_LogEntry a, _LogEntry b) => b.date.compareTo(a.date),
    );
    return entries;
  }

  Future<void> _pickRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range,
      helpText: AppStrings.choosePeriod,
      saveText: AppStrings.confirm,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _range = picked);
    await _load();
  }

  Future<void> _resetFilters() async {
    setState(() {
      _searchController.clear();
      _type = MovementType.all;
      _itemCode = null;
      _representativeId = null;
      _range = null;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final InventoryProvider inventory = context.watch<InventoryProvider>();
    final List<Representative> representatives =
        context.watch<RepresentativeProvider>().allRepresentatives;

    final Widget body = RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 10, bottom: 28),
        children: <Widget>[
          _buildFilters(inventory, representatives),
          _buildCount(),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ..._buildEntries(),
        ],
      ),
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.movementLogTitle)),
      body: body,
    );
  }

  Widget _buildFilters(
    InventoryProvider inventory,
    List<Representative> representatives,
  ) {
    final bool showRepresentative = _type != MovementType.inbound;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                key: const Key('movement-search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: AppStrings.searchMovementsHint,
                  hintStyle: const TextStyle(fontSize: 11.5),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: IconButton(
                    tooltip: AppStrings.search,
                    onPressed: _load,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _typeChip(MovementType.all, AppStrings.allMovements),
                  _typeChip(MovementType.inbound, AppStrings.inbound),
                  _typeChip(MovementType.outbound, AppStrings.outbound),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const Key('movement-item-filter'),
                isExpanded: true,
                value: _itemCode,
                decoration: const InputDecoration(
                  labelText: AppStrings.selectItem,
                  isDense: true,
                ),
                items: <DropdownMenuItem<String?>>[
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(AppStrings.allItems),
                  ),
                  for (final InventoryItem item in inventory.items)
                    DropdownMenuItem<String?>(
                      value: item.code,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (String? value) async {
                  setState(() => _itemCode = value);
                  await _load();
                },
              ),
              if (showRepresentative) ...<Widget>[
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  key: const Key('movement-representative-filter'),
                  isExpanded: true,
                  value: _representativeId,
                  decoration: const InputDecoration(
                    labelText: AppStrings.representativeLabel,
                    isDense: true,
                  ),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text(AppStrings.all),
                    ),
                    for (final Representative representative in representatives)
                      DropdownMenuItem<int?>(
                        value: representative.id,
                        child: Text(
                          representative.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (int? value) async {
                    setState(() => _representativeId = value);
                    await _load();
                  },
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('movement-date-range'),
                      onPressed: _pickRange,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(42),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.date_range_outlined, size: 16),
                      label: Text(
                        _range == null
                            ? AppStrings.periodLabel
                            : '${DateFormatter.formatDate(_range!.start)} — '
                                '${DateFormatter.formatDate(_range!.end)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    key: const Key('movement-reset-filters'),
                    tooltip: AppStrings.resetFilters,
                    onPressed: _resetFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeChip(MovementType type, String label) {
    final bool selected = _type == type;
    return ChoiceChip(
      key: Key('movement-type-${type.name}'),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) async {
        setState(() {
          _type = type;
          if (type == MovementType.inbound) {
            _representativeId = null;
          }
        });
        await _load();
      },
    );
  }

  Widget _buildCount() {
    final int count = _entries.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        '${AppStrings.movementsCount}: $count',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  List<Widget> _buildEntries() {
    final List<_LogEntry> entries = _entries;
    if (entries.isEmpty) {
      return <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            children: <Widget>[
              const Icon(
                Icons.inbox_outlined,
                size: 40,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.noMovementsFound,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return entries
        .map(
          (_LogEntry entry) => _MovementCard(
            entry: entry,
            onTap: () => entry.isInbound
                ? showInboundDetailsSheet(context, entry.inbound!)
                : showOutboundDetailsSheet(context, entry.outbound!),
          ),
        )
        .toList();
  }
}

/// عنصر واحد في الخط الزمني (وارد أو منصرف).
class _LogEntry {
  _LogEntry.inbound(InboundTransaction transaction)
      : inbound = transaction,
        outbound = null,
        date = transaction.transactionDate;

  _LogEntry.outbound(OutboundTransaction transaction)
      : inbound = null,
        outbound = transaction,
        date = transaction.transactionDate;

  final InboundTransaction? inbound;
  final OutboundTransaction? outbound;
  final DateTime date;

  bool get isInbound => inbound != null;

  bool get isPetrol => isInbound
      ? inbound!.itemCode == InventoryItem.petrolCode
      : outbound!.itemCode == InventoryItem.petrolCode;

  String get itemName => isInbound
      ? (inbound!.itemName ?? '—')
      : (outbound!.itemName ?? '—');

  String get quantityLabel => isPetrol
      ? NumberFormatter.liters(
          isInbound ? inbound!.totalLiters : outbound!.totalLiters,
        )
      : NumberFormatter.books(
          isInbound ? inbound!.bookQuantity : outbound!.bookQuantity,
        );

  String get dayName => isInbound ? inbound!.dayName : outbound!.dayName;

  bool get isSigned => isInbound
      ? (inbound!.delivererSignature?.isNotEmpty ?? false) ||
          (inbound!.receiverSignature?.isNotEmpty ?? false)
      : (outbound!.delivererSignature?.isNotEmpty ?? false) ||
          (outbound!.receiverSignature?.isNotEmpty ?? false);
}

/// بطاقة حركة واحدة في السجل.
class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.entry, required this.onTap});

  final _LogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isInbound = entry.isInbound;
    final Color accent = isInbound ? AppColors.success : AppColors.primary;
    final String day = entry.dayName.trim().isEmpty
        ? DateFormatter.dayName(entry.date)
        : entry.dayName;

    final List<String> details = isInbound
        ? <String>[
            '${AppStrings.delivererFromAdmin}: ${entry.inbound!.deliveredBy}',
            '${AppStrings.receiverKeeper}: ${entry.inbound!.receivedBy}',
          ]
        : <String>[
            '${AppStrings.representativeLabel}: '
                '${entry.outbound!.representativeNameSnapshot}',
            '${AppStrings.adminOrderNumber}: '
                '${entry.outbound!.adminOrderNumber}',
          ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accent.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      isInbound ? AppStrings.inbound : AppStrings.outbound,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (entry.isSigned)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 6),
                      child: Icon(
                        Icons.draw_outlined,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    entry.quantityLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final String line in details)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                '$day • ${DateFormatter.formatDate(entry.date)} • '
                '${DateFormatter.formatTime(entry.date)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
