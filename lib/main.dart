import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const GhareluHisabApp());
}

class GhareluHisabApp extends StatelessWidget {
  const GhareluHisabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gharelu Hisab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HisabHomePage(),
    );
  }
}

class HisabEntry {
  final String id;
  final String title;
  final double amount;
  final bool isIncome;
  final String date;

  HisabEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'isIncome': isIncome,
        'date': date,
      };

  factory HisabEntry.fromJson(Map<String, dynamic> json) => HisabEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        isIncome: json['isIncome'] as bool,
        date: json['date'] as String,
      );
}

class HisabHomePage extends StatefulWidget {
  const HisabHomePage({super.key});

  @override
  State<HisabHomePage> createState() => _HisabHomePageState();
}

class _HisabHomePageState extends State<HisabHomePage> {
  final List<HisabEntry> _entries = [];
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  bool _isIncome = false;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<File> _getDataFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/gharelu_hisab_data.json');
  }

  Future<void> _loadEntries() async {
    try {
      final file = await _getDataFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        setState(() {
          _entries.clear();
          _entries.addAll(
            decoded.map((e) => HisabEntry.fromJson(e as Map<String, dynamic>)),
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _saveEntries() async {
    try {
      final file = await _getDataFile();
      await file.writeAsString(
        jsonEncode(_entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void _addEntry() {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (title.isEmpty || amount == null || amount <= 0) return;

    final entry = HisabEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      amount: amount,
      isIncome: _isIncome,
      date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );

    setState(() {
      _entries.insert(0, entry);
      _titleController.clear();
      _amountController.clear();
    });
    _saveEntries();
  }

  void _deleteEntry(String id) {
    setState(() {
      _entries.removeWhere((item) => item.id == id);
    });
    _saveEntries();
  }

  double get _totalIncome => _entries
      .where((e) => e.isIncome)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get _totalExpense => _entries
      .where((e) => !e.isIncome)
      .fold(0.0, (sum, item) => sum + item.amount);

  @override
  Widget build(BuildContext context) {
    final balance = _totalIncome - _totalExpense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gharelu Hisab'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.teal.shade200),
            ),
            child: Column(
              children: [
                const Text('Balance', style: TextStyle(fontSize: 14)),
                Text(
                  balance.toStringAsFixed(0),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Income: ${_totalIncome.toStringAsFixed(0)}'),
                    Text('Expense: ${_totalExpense.toStringAsFixed(0)}'),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Expense'),
                      selected: !_isIncome,
                      onSelected: (_) => setState(() => _isIncome = false),
                    ),
                    const SizedBox(width: 4),
                    ChoiceChip(
                      label: const Text('Income'),
                      selected: _isIncome,
                      onSelected: (_) => setState(() => _isIncome = true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _addEntry,
                    child: const Text('Save Entry'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                final item = _entries[index];
                return ListTile(
                  leading: Icon(
                    item.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                    color: item.isIncome ? Colors.green : Colors.red,
                  ),
                  title: Text(item.title),
                  subtitle: Text(item.date),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.amount.toStringAsFixed(0),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteEntry(item.id),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
