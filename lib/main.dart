import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDb.instance.database;
  runApp(const CoconutApp());
}

final money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final dateFmt = DateFormat('dd MMM yyyy');

class AppDb {
  AppDb._();
  static final instance = AppDb._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'coconut_business.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''CREATE TABLE entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL,
        item TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL DEFAULT 'kg',
        amount REAL NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )''');
    });
    return _db!;
  }

  Future<void> add(String kind, String item, double qty, String unit,
      double amount, String note) async {
    final db = await database;
    await db.insert('entries', {
      'kind': kind, 'item': item, 'quantity': qty, 'unit': unit,
      'amount': amount, 'note': note, 'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update(int id, String kind, String item, double qty, String unit,
      double amount, String note) async {
    final db = await database;
    await db.update('entries', {
      'kind': kind, 'item': item, 'quantity': qty, 'unit': unit,
      'amount': amount, 'note': note,
    }, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, Object?>>> all() async {
    final db = await database;
    return db.query('entries', orderBy: 'created_at DESC');
  }
}

class CoconutApp extends StatelessWidget {
  const CoconutApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Coconut Business Manager',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF276749)),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF7F9F6),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  Future<List<Map<String, Object?>>> load() => AppDb.instance.all();

  Future<void> openEntry(String kind, {Map<String, Object?>? existing}) async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => EntryPage(kind: kind, existing: existing),
    ));
    if (mounted) setState(() {});
  }

  Future<void> deleteEntry(Map<String, Object?> entry) async {
    final id = (entry['id'] as num).toInt();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete this record?'),
      content: const Text('This record will be permanently deleted from this phone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (ok == true) {
      await AppDb.instance.delete(id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Dashboard', 'Inventory', 'Records'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab]), centerTitle: false),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: load(),
        builder: (context, snap) {
          final rows = snap.data ?? [];
          final sales = rows.where((e) => e['kind'] == 'Sale')
              .fold<double>(0, (s, e) => s + (e['amount'] as num).toDouble());
          final expenses = rows.where((e) => e['kind'] == 'Expense' || e['kind'] == 'Purchase')
              .fold<double>(0, (s, e) => s + (e['amount'] as num).toDouble());
          if (tab == 1) return InventoryView(rows: rows);
          if (tab == 2) return RecordsView(rows: rows,
            onEdit: (e) => openEntry(e['kind'] as String, existing: e),
            onDelete: deleteEntry);
          return DashboardView(sales: sales, expenses: expenses, rows: rows,
            onAdd: openEntry);
        },
      ),
      floatingActionButton: tab == 2 ? null : FloatingActionButton.extended(
        onPressed: () => _showAddMenu(context),
        icon: const Icon(Icons.add),
        label: const Text('Add record'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Records'),
        ],
      ),
    );
  }

  void _showAddMenu(BuildContext context) {
    showModalBottomSheet(context: context, builder: (ctx) => SafeArea(
      child: Wrap(children: [
        for (final k in ['Purchase', 'Production', 'Sale', 'Expense'])
          ListTile(leading: Icon(_icon(k)), title: Text('Add $k'),
            onTap: () { Navigator.pop(ctx); openEntry(k); }),
      ]),
    ));
  }
}

IconData _icon(String kind) => switch (kind) {
  'Purchase' => Icons.shopping_cart_outlined,
  'Production' => Icons.precision_manufacturing_outlined,
  'Sale' => Icons.point_of_sale_outlined,
  _ => Icons.payments_outlined,
};

class DashboardView extends StatelessWidget {
  final double sales, expenses;
  final List<Map<String, Object?>> rows;
  final Future<void> Function(String) onAdd;
  const DashboardView({super.key, required this.sales, required this.expenses,
    required this.rows, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('COCONUT BUSINESS MANAGER', style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 4),
      Text(today, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 16),
      Wrap(spacing: 12, runSpacing: 12, children: [
        _metric(context, 'Sales recorded', money.format(sales), Icons.trending_up),
        _metric(context, 'Purchases + expenses', money.format(expenses), Icons.account_balance_wallet_outlined),
        _metric(context, 'Net cash movement', money.format(sales - expenses), Icons.summarize_outlined),
        _metric(context, 'Total records', '${rows.length}', Icons.receipt_long_outlined),
      ]),
      const SizedBox(height: 22),
      Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, childAspectRatio: 2.8, crossAxisSpacing: 10, mainAxisSpacing: 10,
        children: ['Purchase', 'Production', 'Sale', 'Expense'].map((k) =>
          FilledButton.tonalIcon(onPressed: () => onAdd(k), icon: Icon(_icon(k)),
            label: Text(k))).toList()),
      const SizedBox(height: 20),
      Text('Recent activity', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (rows.isEmpty) const Card(child: Padding(
        padding: EdgeInsets.all(18), child: Text('No records yet. Add your first purchase, production batch, sale or expense.')))
      else ...rows.take(5).map((e) => RecordTile(entry: e)),
      const SizedBox(height: 80),
    ]);
  }

  Widget _metric(BuildContext context, String label, String value, IconData icon) =>
    SizedBox(width: MediaQuery.of(context).size.width / 2 - 24,
      child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 10),
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]))));
}

class InventoryView extends StatelessWidget {
  final List<Map<String, Object?>> rows;
  const InventoryView({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final stock = <String, double>{};
    for (final e in rows) {
      final item = e['item'] as String;
      final qty = (e['quantity'] as num).toDouble();
      final unit = e['unit'] as String;
      final key = '$item ($unit)';
      if (e['kind'] == 'Purchase' || e['kind'] == 'Production') stock[key] = (stock[key] ?? 0) + qty;
      if (e['kind'] == 'Production use' || e['kind'] == 'Sale') stock[key] = (stock[key] ?? 0) - qty;
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Stock estimate from recorded quantities', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      if (stock.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Your stock will appear here after you add records.')))
      else ...stock.entries.map((e) => Card(child: ListTile(
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text(e.key), trailing: Text(e.value.toStringAsFixed(2),
          style: Theme.of(context).textTheme.titleMedium)))),
      const SizedBox(height: 80),
    ]);
  }
}

class RecordsView extends StatelessWidget {
  final List<Map<String, Object?>> rows;
  final ValueChanged<Map<String, Object?>> onEdit;
  final ValueChanged<Map<String, Object?>> onDelete;
  const RecordsView({super.key, required this.rows, required this.onEdit, required this.onDelete});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('Tap the three-dot menu on a purchase, sale or expense to edit or delete it.'),
    const SizedBox(height: 10),
    if (rows.isEmpty) const Text('No business records yet.')
    else ...rows.map((e) => RecordTile(entry: e,
      onEdit: ['Purchase', 'Sale', 'Expense'].contains(e['kind']) ? () => onEdit(e) : null,
      onDelete: ['Purchase', 'Sale', 'Expense'].contains(e['kind']) ? () => onDelete(e) : null)),
    const SizedBox(height: 24),
  ]);
}

class RecordTile extends StatelessWidget {
  final Map<String, Object?> entry;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  const RecordTile({super.key, required this.entry, this.onEdit, this.onDelete});
  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(entry['created_at'] as String? ?? '');
    return Card(child: ListTile(
      leading: CircleAvatar(child: Icon(_icon(entry['kind'] as String))),
      title: Text('${entry['kind']} • ${entry['item']}'),
      subtitle: Text('${(entry['quantity'] as num).toStringAsFixed(2)} ${entry['unit']}'
        '${(entry['note'] as String).isEmpty ? '' : ' • ${entry['note']}'}'
        '${dt == null ? '' : '\n${dateFmt.format(dt)}'}'),
      isThreeLine: (entry['note'] as String).isNotEmpty,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(money.format((entry['amount'] as num).toDouble())),
        if (onEdit != null || onDelete != null) PopupMenuButton<String>(
          onSelected: (v) { if (v == 'edit') onEdit?.call(); if (v == 'delete') onDelete?.call(); },
          itemBuilder: (_) => [
            if (onEdit != null) const PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Edit'))),
            if (onDelete != null) const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete'))),
          ],
        ),
      ]),
    ));
  }
}

class EntryPage extends StatefulWidget {
  final String kind;
  final Map<String, Object?>? existing;
  const EntryPage({super.key, required this.kind, this.existing});
  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  final formKey = GlobalKey<FormState>();

  @override
  String? selectedItem;

  void initState() {
    super.initState();
    selectedItem = suggestions.first;
    piecesCtrl.addListener(_updatePurchaseTotal);
    rateCtrl.addListener(_updatePurchaseTotal);
    final e = widget.existing;
    if (e != null) {
      selectedItem = e['item'] as String? ?? suggestions.first;
      itemCtrl.text = selectedItem!;
      qtyCtrl.text = (e['quantity'] as num).toString();
      amountCtrl.text = (e['amount'] as num).toString();
      unit = e['unit'] as String? ?? 'kg';
      final note = e['note'] as String? ?? '';
      noteCtrl.text = note;
      if (widget.kind == 'Purchase') {
        final supplierMatch = RegExp(r'Farm/Supplier: (.*?) \|').firstMatch(note);
        final rateMatch = RegExp(r'Rate: ₹([0-9.]+)/piece').firstMatch(note);
        supplierCtrl.text = supplierMatch?.group(1) ?? '';
        piecesCtrl.text = (e['quantity'] as num).toInt().toString();
        rateCtrl.text = rateMatch?.group(1) ?? ((e['quantity'] as num) == 0 ? '0' : ((e['amount'] as num) / (e['quantity'] as num)).toStringAsFixed(2));
        final cleaned = note.replaceFirst(RegExp(r'^Farm/Supplier: .*? \| Rate: ₹[0-9.]+/piece \| ?'), '');
        noteCtrl.text = cleaned;
      }
    }
  }

  void _updatePurchaseTotal() {
    if (widget.kind != 'Purchase') return;
    final pieces = double.tryParse(piecesCtrl.text) ?? 0;
    final rate = double.tryParse(rateCtrl.text) ?? 0;
    final total = pieces * rate;
    final value = total == 0 ? '' : total.toStringAsFixed(2);
    if (amountCtrl.text != value) amountCtrl.text = value;
  }
  final itemCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final rawInputCtrl = TextEditingController();
  final copraCtrl = TextEditingController();
  final shellCtrl = TextEditingController();
  final huskCtrl = TextEditingController();
  final supplierCtrl = TextEditingController();
  final piecesCtrl = TextEditingController();
  final rateCtrl = TextEditingController();
  String unit = 'kg';
  String method = 'Combined processing batch';
  bool saving = false;

  List<String> get suggestions => switch (widget.kind) {
    'Purchase' => ['Raw coconut'],
    'Production' => ['Copra', 'Coconut shell', 'Coconut husk'],
    'Sale' => ['Copra', 'Coconut shell', 'Coconut husk'],
    _ => ['Labour', 'Electricity', 'Transport', 'Repairs', 'Packaging', 'Other'],
  };

  @override
  void dispose() {
    itemCtrl.dispose(); qtyCtrl.dispose(); amountCtrl.dispose(); noteCtrl.dispose();
    rawInputCtrl.dispose(); copraCtrl.dispose(); shellCtrl.dispose(); huskCtrl.dispose();
    supplierCtrl.dispose(); piecesCtrl.dispose(); rateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.existing == null ? 'Add ${widget.kind}' : 'Edit ${widget.kind}')),
    body: Form(key: formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButtonFormField<String>(
        value: selectedItem,
        decoration: const InputDecoration(labelText: 'Item / product', border: OutlineInputBorder()),
        items: suggestions.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
        onChanged: (v) { selectedItem = v ?? suggestions.first; itemCtrl.text = selectedItem!; },
      ),
      const SizedBox(height: 12),
      if (widget.kind == 'Purchase') ...[
        TextFormField(controller: supplierCtrl,
          decoration: const InputDecoration(labelText: 'Farm / supplier name', border: OutlineInputBorder()),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter farm or supplier name' : null),
        const SizedBox(height: 12),
        TextFormField(controller: piecesCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Number of coconuts (pieces)', border: OutlineInputBorder()),
          validator: (v) => (int.tryParse(v ?? '') == null || int.parse(v!) <= 0) ? 'Enter number of pieces' : null),
        const SizedBox(height: 12),
        TextFormField(controller: rateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Purchase rate (₹ per coconut)', border: OutlineInputBorder()),
          validator: (v) => (double.tryParse(v ?? '') == null || double.parse(v!) < 0) ? 'Enter a valid rate per coconut' : null),
        const SizedBox(height: 12),
        Text('Purchase value is calculated as number of coconuts × rate per coconut.', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
      ],
      if (widget.kind == 'Production') ...[
        DropdownButtonFormField<String>(
          value: method,
          decoration: const InputDecoration(labelText: 'Processing stage', border: OutlineInputBorder()),
          items: const ['Dehusking and shelling', 'Kernel drying', 'Combined processing batch', 'Other']
            .map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => method = v ?? method,
        ),
        const SizedBox(height: 12),
        TextFormField(controller: rawInputCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Raw coconuts used (kg)', border: OutlineInputBorder()),
          validator: (v) => (double.tryParse(v ?? '') == null || double.parse(v!) <= 0) ? 'Enter raw coconut input in kg' : null),
        const SizedBox(height: 12),
        Text('Finished product outputs (kg)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final field in [(copraCtrl, 'Copra output (kg)'), (shellCtrl, 'Shell output (kg)'), (huskCtrl, 'Husk output (kg)')]) ...[
          TextFormField(controller: field.$1, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: field.$2, border: const OutlineInputBorder()),
            validator: (v) => (double.tryParse(v ?? '') == null || double.parse(v!) < 0) ? 'Enter 0 or a positive quantity' : null),
          const SizedBox(height: 10),
        ],
      ] else if (widget.kind != 'Purchase') ...[
        TextFormField(controller: qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
          validator: (v) => (double.tryParse(v ?? '') == null || double.parse(v!) <= 0) ? 'Enter a quantity greater than zero' : null),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: unit,
          decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder()),
          items: const ['kg', 'litre', 'piece', 'bag', 'tonne'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => unit = v ?? 'kg'),
        const SizedBox(height: 12),
      ],
      if (widget.kind == 'Purchase')
        TextFormField(controller: amountCtrl, readOnly: true,
          decoration: const InputDecoration(labelText: 'Calculated purchase total (₹)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.currency_rupee)))
      else
        TextFormField(controller: amountCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Total amount (₹)', border: OutlineInputBorder()),
          validator: (v) => (double.tryParse(v ?? '') == null || double.parse(v!) < 0) ? 'Enter a valid amount' : null),
      const SizedBox(height: 12),
      TextField(controller: noteCtrl, maxLines: 2,
        decoration: const InputDecoration(labelText: 'Notes (optional)', border: OutlineInputBorder())),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: saving ? null : save, icon: const Icon(Icons.save),
        label: Text(saving ? 'Saving...' : (widget.existing == null ? 'Save ${widget.kind}' : 'Update ${widget.kind}'))),
    ])),
  );

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    final note = noteCtrl.text.trim();
    if (widget.kind == 'Production') {
      final rawQty = double.parse(rawInputCtrl.text);
      await AppDb.instance.add('Production use', 'Raw coconut', rawQty, 'kg', 0,
        '$note | Stage: $method');
      final processingCost = double.parse(amountCtrl.text);
      if (processingCost > 0) {
        await AppDb.instance.add('Expense', 'Production processing cost',
          1, 'batch', processingCost, '$note | Stage: $method');
      }
      for (final output in [
        ('Copra', copraCtrl.text),
        ('Coconut shell', shellCtrl.text),
        ('Coconut husk', huskCtrl.text),
      ]) {
        final q = double.parse(output.$2);
        if (q > 0) {
          await AppDb.instance.add('Production', output.$1, q, 'kg', 0,
            '$note | Stage: $method');
        }
      }
    } else if (widget.kind == 'Purchase') {
      final pieces = int.parse(piecesCtrl.text);
      final rate = double.parse(rateCtrl.text);
      final supplier = supplierCtrl.text.trim();
      final purchaseNote = 'Farm/Supplier: $supplier | Rate: ₹${rate.toStringAsFixed(2)}/piece | $note';
      if (widget.existing == null) {
        await AppDb.instance.add('Purchase', 'Raw coconut', pieces.toDouble(), 'pieces',
          double.parse(amountCtrl.text), purchaseNote);
      } else {
        await AppDb.instance.update((widget.existing!['id'] as num).toInt(), 'Purchase', 'Raw coconut',
          pieces.toDouble(), 'pieces', double.parse(amountCtrl.text), purchaseNote);
      }
    } else {
      final item = itemCtrl.text.isEmpty ? suggestions.first : itemCtrl.text;
      if (widget.existing == null) {
        await AppDb.instance.add(widget.kind, item, double.parse(qtyCtrl.text), unit,
          double.parse(amountCtrl.text), note);
      } else {
        await AppDb.instance.update((widget.existing!['id'] as num).toInt(), widget.kind, item,
          double.parse(qtyCtrl.text), unit, double.parse(amountCtrl.text), note);
      }
    }
    if (mounted) Navigator.pop(context);
  }
}
