import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../models/models.dart';
import '../services/export_service.dart';
import '../services/sync_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  List<AccountModel> _accounts = [];
  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  String? _selectedAccountId;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final accounts = await AppDatabase.instance.getAccounts();
    final categories = await AppDatabase.instance.getCategories();
    final transactions = await AppDatabase.instance.getTransactions(accountId: _selectedAccountId);
    setState(() {
      _accounts = accounts;
      _categories = categories;
      _transactions = transactions;
    });
  }

  Future<void> _runSync() async {
    setState(() => _isSyncing = true);
    final msg = await SyncService.syncNow();
    await _loadData();
    setState(() => _isSyncing = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  double get _totalIn => _transactions.where((t) => t.type == 'IN').fold(0.0, (s, t) => s + t.amount);
  double get _totalOut => _transactions.where((t) => t.type == 'OUT').fold(0.0, (s, t) => s + t.amount);

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 750;
    final accountsMap = {for (var a in _accounts) a.id: a};
    final categoriesMap = {for (var c in _categories) c.id: c};

    final bodyContent = IndexedStack(
      index: _selectedIndex,
      children: [
        _buildDashboard(accountsMap, categoriesMap),
        _buildAccountsTab(),
        _buildCategoriesTab(),
        _buildSyncSettingsTab(),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('المحاسب الصغير'),
        actions: [
          IconButton(
            tooltip: 'تصدير Excel',
            icon: const Icon(Icons.table_view),
            onPressed: () => ExportService.exportToExcel(_transactions, accountsMap, categoriesMap),
          ),
          IconButton(
            tooltip: 'تصدير PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () => ExportService.exportToPdf(_transactions, accountsMap),
          ),
          _isSyncing
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : IconButton(
                  tooltip: 'مزامنة الآن',
                  icon: const Icon(Icons.sync),
                  onPressed: _runSync,
                ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(icon: Icon(Icons.receipt_long), label: Text('القيود')),
                    NavigationRailDestination(icon: Icon(Icons.account_balance_wallet), label: Text('الحسابات')),
                    NavigationRailDestination(icon: Icon(Icons.category), label: Text('التصنيفات')),
                    NavigationRailDestination(icon: Icon(Icons.cloud_sync), label: Text('المزامنة')),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.receipt_long), label: 'القيود'),
                NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'الحسابات'),
                NavigationDestination(icon: Icon(Icons.category), label: 'التصنيفات'),
                NavigationDestination(icon: Icon(Icons.cloud_sync), label: 'المزامنة'),
              ],
            ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _showAddTransactionDialog,
              icon: const Icon(Icons.add),
              label: const Text('قيد جديد'),
            )
          : _selectedIndex == 1
              ? FloatingActionButton.extended(
                  onPressed: _showAddAccountDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('حساب جديد'),
                )
              : null,
    );
  }

  Widget _buildDashboard(Map<String, AccountModel> accountsMap, Map<String, CategoryModel> categoriesMap) {
    final balance = _totalIn - _totalOut;
    final df = DateFormat('yyyy-MM-dd HH:mm');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _summaryCard('إجمالي الدخل', _totalIn, Colors.green),
              const SizedBox(width: 8),
              _summaryCard('إجمالي المصروف', _totalOut, Colors.red),
              const SizedBox(width: 8),
              _summaryCard('الرصيد الصافي', balance, Colors.blue),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonFormField<String?>(
            value: _selectedAccountId,
            decoration: const InputDecoration(
              labelText: 'تصفية حسب الحساب',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('جميع الحسابات')),
              ..._accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.currency})'))),
            ],
            onChanged: (val) {
              _selectedAccountId = val;
              _loadData();
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _transactions.isEmpty
              ? const Center(child: Text('لا توجد عمليات مسجلة بعد'))
              : ListView.builder(
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final tx = _transactions[index];
                    final isIn = tx.type == 'IN';
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isIn ? Colors.green.shade100 : Colors.red.shade100,
                          child: Icon(isIn ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isIn ? Colors.green : Colors.red),
                        ),
                        title: Text(tx.note.isEmpty ? (categoriesMap[tx.categoryId]?.title ?? 'عملية') : tx.note),
                        subtitle: Text(
                          '${accountsMap[tx.accountId]?.name ?? ''} • ${df.format(DateTime.fromMillisecondsSinceEpoch(tx.transactionDate))}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${isIn ? '+' : '-'}${tx.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isIn ? Colors.green : Colors.red,
                                fontSize: 15,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () async {
                                await AppDatabase.instance.deleteTransaction(tx.id);
                                _loadData();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _summaryCard(String title, double amount, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                amount.toStringAsFixed(2),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _accounts.length,
      itemBuilder: (context, index) {
        final acc = _accounts[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.account_balance),
            title: Text(acc.name),
            subtitle: Text('${acc.type} • العملة: ${acc.currency}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                await AppDatabase.instance.deleteAccount(acc.id);
                _loadData();
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoriesTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final cat = _categories[index];
        return Card(
          child: ListTile(
            leading: Icon(cat.kind == 'IN' ? Icons.add_circle : Icons.remove_circle,
                color: cat.kind == 'IN' ? Colors.green : Colors.red),
            title: Text(cat.title),
            subtitle: Text(cat.kind == 'IN' ? 'تصنيف دخل' : 'تصنيف مصروف'),
          ),
        );
      },
    );
  }

  Widget _buildSyncSettingsTab() {
    final urlCtrl = TextEditingController();
    final keyCtrl = TextEditingController();
    SyncService.loadConfig().then((cfg) {
      urlCtrl.text = cfg['url']!;
      keyCtrl.text = cfg['key']!;
    });

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'إعدادات المزامنة السحابية (Supabase)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('أدخل نفس الرابط والمفتاح في الهاتف والكمبيوتر لمزامنة جميع الحسابات والقيود تلقائياً.'),
          const SizedBox(height: 16),
          TextField(
            controller: urlCtrl,
            decoration: const InputDecoration(
              labelText: 'Supabase Project URL',
              hintText: 'https://xxxx.supabase.co',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: keyCtrl,
            decoration: const InputDecoration(
              labelText: 'Supabase Anon Key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              await SyncService.saveConfig(urlCtrl.text, keyCtrl.text);
              await _runSync();
            },
            icon: const Icon(Icons.save),
            label: const Text('حفظ ومزامنة البيانات الآن'),
          ),
        ],
      ),
    );
  }

  void _showAddAccountDialog() {
    final nameCtrl = TextEditingController();
    String type = 'صندوق';
    String currency = 'ر.ي';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة حساب جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الحساب أو العميل')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: type,
              items: ['صندوق', 'بنك', 'عميل', 'مورد'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => type = v!,
              decoration: const InputDecoration(labelText: 'نوع الحساب'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: currency,
              items: ['ر.ي', 'ر.س', 'دولار'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => currency = v!,
              decoration: const InputDecoration(labelText: 'العملة'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await AppDatabase.instance.upsertAccount(
                AccountModel(
                  id: const Uuid().v4(),
                  name: nameCtrl.text.trim(),
                  type: type,
                  currency: currency,
                  updatedAt: DateTime.now().millisecondsSinceEpoch,
                ),
              );
              if (mounted) Navigator.pop(ctx);
              _loadData();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showAddTransactionDialog() {
    if (_accounts.isEmpty || _categories.isEmpty) return;
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String accountId = _selectedAccountId ?? _accounts.first.id;
    String categoryId = _categories.first.id;
    String type = 'IN';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('تسجيل قيد مالي'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'IN', label: Text('دخل / له')),
                    ButtonSegment(value: 'OUT', label: Text('مصروف / عليه')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => setDialogState(() => type = s.first),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: accountId,
                  items: _accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                  onChanged: (v) => accountId = v!,
                  decoration: const InputDecoration(labelText: 'الحساب'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: categoryId,
                  items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.title))).toList(),
                  onChanged: (v) => categoryId = v!,
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'المبلغ'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'البيان / الملاحظة'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                final now = DateTime.now().millisecondsSinceEpoch;
                await AppDatabase.instance.upsertTransaction(
                  TransactionModel(
                    id: const Uuid().v4(),
                    accountId: accountId,
                    categoryId: categoryId,
                    amount: amount,
                    type: type,
                    note: noteCtrl.text.trim(),
                    transactionDate: now,
                    updatedAt: now,
                  ),
                );
                if (mounted) Navigator.pop(ctx);
                _loadData();
              },
              child: const Text('حفظ القيد'),
            ),
          ],
        ),
      ),
    );
  }
}
