// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models.dart';
import '../voucher_storage.dart';

// ================== Color Palette (from CSS vars) ==================
const Color kcPrimary = Color(0xFF2C3E50);
const Color kcSecondary = Color(0xFF3498DB);
const Color kcAccent = Color(0xFFE74C3C);
const Color kcSuccess = Color(0xFF27AE60);
const Color kcWarning = Color(0xFFF39C12);
const Color kcLight = Color(0xFFECF0F1);
const Color kcDark = Color(0xFF2C3E50);
const Color kcText = Color(0xFF333333);
const Color kcBorder = Color(0xFFBDC3C7);

class VoucherScreen extends StatefulWidget {
  const VoucherScreen({super.key});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  late Voucher voucher;
  List<Voucher> allVouchers = [];
  List<Voucher> searchResults = [];
  String searchTerm = '';

  @override
  void initState() {
    super.initState();
    voucher = emptyVoucher();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    final list = await VoucherStorage.loadAll();
    setState(() {
      allVouchers = list;
    });
  }

  void _newVoucher() {
    setState(() {
      voucher = emptyVoucher();
    });
  }

  Future<void> _saveVoucher() async {
    try {
      final path = await VoucherStorage.saveVoucher(voucher);
      await _loadVouchers();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Voucher saved:\n$path'),
          backgroundColor: kcSecondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving voucher: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  void _search() {
    final term = searchTerm.trim().toLowerCase();
    if (term.isEmpty) {
      setState(() => searchResults = []);
      return;
    }
    final results = allVouchers.where((v) {
      return v.voucherNo.toLowerCase().contains(term) ||
          v.payee.toLowerCase().contains(term) ||
          v.bankName.toLowerCase().contains(term);
    }).toList();
    setState(() => searchResults = results);
  }

  void _loadVoucher(Voucher v) {
    setState(() {
      voucher = v;
    });
  }

  Future<void> _deleteVoucher(Voucher v) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Voucher'),
        content: Text('Delete ${v.voucherNo}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kcAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await VoucherStorage.deleteVoucher(v.voucherNo);
      await _loadVouchers();
      _search();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  Future<void> _openVouchersFolder() async {
    try {
      final dir = await VoucherStorage.vouchersDirectory();
      final path = dir.path;
      if (Platform.isWindows) {
        await Process.run('explorer.exe', [path]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [path]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [path]);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open folder: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  // ================== Export / Import (.json) ==================

  Future<void> _exportVoucher() async {
    try {
      final jsonMap = voucherToJson(voucher);
      final jsonString = const JsonEncoder.withIndent('  ').convert(jsonMap);

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export Voucher (.json)',
        fileName: '${voucher.voucherNo}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (savePath == null) return;

      final file = File(savePath);
      await file.writeAsString(jsonString, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported to:\n$savePath'),
          backgroundColor: kcSecondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  Future<void> _importVoucher() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Import Voucher (.json)',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.isEmpty) return;

      final path = result.files.first.path;
      if (path == null) return;

      final file = File(path);
      final jsonString = await file.readAsString();
      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      final imported = voucherFromJson(jsonMap);

      setState(() {
        voucher = imported;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported from:\n$path'),
          backgroundColor: kcSecondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  // ================== PDF generation ==================

  pw.Widget _pdfLabelValue(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 120,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value.isEmpty ? 'N/A' : value,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _generatePdf() async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'KASENENGWA TOWN COUNCIL',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'PAYMENT VOUCHER',
                        style: const pw.TextStyle(fontSize: 14),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        '(TO BE COMPLETED IN DUPLICATE)',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontStyle: pw.FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                _pdfLabelValue('Voucher No', voucher.voucherNo),
                _pdfLabelValue('Date', voucher.date),
                _pdfLabelValue('Payee', voucher.payee),
                _pdfLabelValue('Bank', voucher.bankName),
                _pdfLabelValue('Account No', voucher.accountNo),
                _pdfLabelValue('Invoice No', voucher.invoiceNo),
                _pdfLabelValue('Cheque/EFTA No', voucher.chequeNo),
                pw.SizedBox(height: 10),

                pw.Text('Description of Payment:',
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text(voucher.description,
                    style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 8),

                pw.Text('Amount in Words:',
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text(voucher.amountInWords,
                    style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 16),

                pw.Text('BUDGET ALLOCATION DETAILS',
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                ...voucher.budgetLines.take(10).map((line) {
                  final text =
                      '${line.organisation} | ${line.head} | ${line.dept} | ${line.unit} | '
                      '${line.program} | ${line.subProgram} | ${line.commitmentItem} | '
                      '${line.chartOfAccounts} | ${line.accountCode} | ${line.amountK} | ${line.amountN}';
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 2),
                    child: pw.Text(
                      text,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  );
                }),

                pw.SizedBox(height: 16),

                pw.Text('Approvals',
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                _pdfLabelValue(
                    'Prepared By', voucher.approvals.preparedBy),
                _pdfLabelValue(
                    'Checked By', voucher.approvals.checkedBy),
                _pdfLabelValue(
                    'Authorised By', voucher.approvals.authorizedBy),
                _pdfLabelValue(
                    'Approved By', voucher.approvals.approvedBy),

                pw.Spacer(),

                pw.Center(
                  child: pw.Text(
                    'Generated by Kasenengwa Voucher System (Flutter)',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            );
          },
        ),
      );

      final vouchersDir = await VoucherStorage.vouchersDirectory();
      final pdfDir = Directory('${vouchersDir.parent.path}/pdf');
      if (!await pdfDir.exists()) {
        await pdfDir.create(recursive: true);
      }

      final fileName = 'voucher_${voucher.voucherNo}.pdf';
      final file = File('${pdfDir.path}/$fileName');
      final bytes = await pdf.save();
      await file.writeAsBytes(bytes, flush: true);

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => bytes,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved at:\n${file.path}'),
          backgroundColor: kcSecondary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF generation failed: $e'),
          backgroundColor: kcAccent,
        ),
      );
    }
  }

  // ================== UI helpers ==================

  ButtonStyle get _primaryBtnStyle => FilledButton.styleFrom(
        backgroundColor: kcSecondary,
        foregroundColor: Colors.white,
        padding:
            const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      );

  ButtonStyle get _secondaryBtnStyle => OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF95A5A6),
        side: BorderSide.none,
        padding:
            const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      );

  Widget _buildTextField({
    required String label,
    String? hint,
    required String value,
    required ValueChanged<String> onChanged,
    int maxLines = 1,
    double flex = 1,
    bool readOnly = false,
  }) {
    final controller = TextEditingController(text: value)
      ..selection =
          TextSelection.fromPosition(TextPosition(offset: value.length));

    return Expanded(
      flex: (flex * 100).toInt(),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: kcPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: controller,
              readOnly: readOnly,
              maxLines: maxLines,
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: const Color(0xFFFAFAFA),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: kcBorder),
                  borderRadius: BorderRadius.circular(4),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: kcSecondary, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.only(bottom: 30),
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [kcPrimary, kcSecondary],
        ),
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildLogoContainer(
            Image.asset(
              'assets/gov-logo.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: const [
                Text(
                  'KASENENGWA TOWN COUNCIL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black38,
                        blurRadius: 2,
                        offset: Offset(1, 1),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6),
                Text(
                  'PAYMENT VOUCHER',
                  style: TextStyle(
                    color: kcLight,
                    fontSize: 22,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 4),
                Text(
                  '(TO BE COMPLETED IN DUPLICATE)',
                  style: TextStyle(
                    color: kcLight,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _buildLogoContainer(
            Image.asset(
              'assets/kasenengwa-logo.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoContainer(Widget child) {
    return Container(
      width: 120,
      height: 100,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: child,
    );
  }

  Widget _buildManagement() {
    return Container(
      margin: const EdgeInsets.only(bottom: 25),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE9ECEF)),
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 700;
              return Column(
                children: [
                  Flex(
                    direction: isNarrow ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilledButton(
                        style: _primaryBtnStyle,
                        onPressed: _newVoucher,
                        child: const Text('New Voucher'),
                      ),
                      SizedBox(
                        width: isNarrow ? 0 : 16,
                        height: isNarrow ? 12 : 0,
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText:
                                      'Search by voucher number, payee name...',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide:
                                        const BorderSide(color: kcBorder),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: const BorderSide(
                                        color: kcSecondary, width: 1.5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                onChanged: (v) => searchTerm = v,
                                onSubmitted: (_) => _search(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton(
                              style: _primaryBtnStyle,
                              onPressed: _search,
                              child: const Text('Search'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _openVouchersFolder,
                      child: const Text(
                        'Open saved vouchers folder',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 15),
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFDDDDDD)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: searchResults.isEmpty
                ? const Center(
                    child: Text(
                      'No search results yet',
                      style: TextStyle(
                        color: Color(0xFF7F8C8D),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: searchResults.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final v = searchResults[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 15, vertical: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 120,
                              child: Text(
                                v.voucherNo,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                v.payee.isEmpty ? 'No payee' : v.payee,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 100,
                              child: Text(
                                v.date.isEmpty ? 'No date' : v.date,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 100,
                              child: Text(
                                v.bankName.isEmpty ? 'No bank' : v.bankName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                  ),
                                  onPressed: () => _loadVoucher(v),
                                  child: const Text(
                                    'Load',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    foregroundColor: kcAccent,
                                  ),
                                  onPressed: () => _deleteVoucher(v),
                                  child: const Text(
                                    'Delete',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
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

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 30),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE1E1E1)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: kcPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(
              thickness: 2,
              color: kcSecondary,
            ),
            const SizedBox(height: 8),
          ],
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300),
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 20),
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 15,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildHeader(),
                  _buildManagement(),

                  // === Form sections, same order & labels as HTML ===

                  _buildSection(
                    title: '',
                    children: [
                      Row(
                        children: [
                          _buildTextField(
                            label: 'Commitment Ref No.',
                            value: voucher.commitmentRef,
                            onChanged: (v) =>
                                setState(() => voucher.commitmentRef = v),
                          ),
                          _buildTextField(
                            label: 'Payment Voucher No.',
                            value: voucher.voucherNo,
                            onChanged: (_) {},
                            readOnly: true,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'PAYEE',
                            flex: 2,
                            value: voucher.payee,
                            onChanged: (v) =>
                                setState(() => voucher.payee = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'DATE',
                            value: voucher.date,
                            onChanged: (v) =>
                                setState(() => voucher.date = v),
                          ),
                          _buildTextField(
                            label: 'PURCHASE ORDER No.',
                            value: voucher.purchaseOrder,
                            onChanged: (v) => setState(
                                () => voucher.purchaseOrder = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'INVOICE NUMBER',
                            value: voucher.invoiceNo,
                            onChanged: (v) =>
                                setState(() => voucher.invoiceNo = v),
                          ),
                          _buildTextField(
                            label: 'CHEQUE/EFTA NO.',
                            value: voucher.chequeNo,
                            onChanged: (v) =>
                                setState(() => voucher.chequeNo = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'DESCRIPTION OF PAYMENT',
                            maxLines: 3,
                            flex: 2,
                            value: voucher.description,
                            onChanged: (v) =>
                                setState(() => voucher.description = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'AMOUNT IN WORDS',
                            maxLines: 2,
                            flex: 2,
                            value: voucher.amountInWords,
                            onChanged: (v) =>
                                setState(() => voucher.amountInWords = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'BANK ACCOUNT NAME:',
                            value: voucher.bankName,
                            onChanged: (v) =>
                                setState(() => voucher.bankName = v),
                          ),
                          _buildTextField(
                            label: 'ACCOUNT NO.',
                            value: voucher.accountNo,
                            onChanged: (v) =>
                                setState(() => voucher.accountNo = v),
                          ),
                        ],
                      ),
                    ],
                  ),

                  _buildSection(
                    title: 'BUDGET ALLOCATION DETAILS',
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          border:
                              Border.all(color: const Color(0xFFDDDDDD)),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Column(
                            children: [
                              // HEADER ROW (same labels as HTML)
                              Row(
                                children: const [
                                  _BudgetHeaderCell(
                                      'ORGANISATION', width: 140),
                                  _BudgetHeaderCell('Head', width: 80),
                                  _BudgetHeaderCell('Dept', width: 80),
                                  _BudgetHeaderCell('Unit', width: 80),
                                  _BudgetHeaderCell(
                                      'PROGRAME', width: 120),
                                  _BudgetHeaderCell(
                                      'Sub program', width: 120),
                                  _BudgetHeaderCell(
                                      'Commitment item', width: 140),
                                  _BudgetHeaderCell(
                                    'CHART OF ACCOUNTS',
                                    width: 160, // wide enough for one line
                                  ),
                                  _BudgetHeaderCell(
                                      'Account code', width: 120),
                                  _BudgetHeaderCell(
                                      'AMOUNT (K)', width: 110),
                                  _BudgetHeaderCell(
                                      'AMOUNT (N)', width: 110),
                                  _BudgetHeaderCell('Action', width: 90),
                                ],
                              ),

                              // DATA ROWS
                              ...voucher.budgetLines.asMap().entries.map(
                                (entry) {
                                  final i = entry.key;
                                  final line = entry.value;

                                  return Row(
                                    children: [
                                      _BudgetCell(
                                        line.organisation,
                                        (v) => setState(
                                            () => line.organisation = v),
                                        width: 140,
                                      ),
                                      _BudgetCell(
                                        line.head,
                                        (v) =>
                                            setState(() => line.head = v),
                                        width: 80,
                                      ),
                                      _BudgetCell(
                                        line.dept,
                                        (v) =>
                                            setState(() => line.dept = v),
                                        width: 80,
                                      ),
                                      _BudgetCell(
                                        line.unit,
                                        (v) =>
                                            setState(() => line.unit = v),
                                        width: 80,
                                      ),
                                      _BudgetCell(
                                        line.program,
                                        (v) => setState(
                                            () => line.program = v),
                                        width: 120,
                                      ),
                                      _BudgetCell(
                                        line.subProgram,
                                        (v) => setState(
                                            () => line.subProgram = v),
                                        width: 120,
                                      ),
                                      _BudgetCell(
                                        line.commitmentItem,
                                        (v) => setState(
                                            () => line.commitmentItem = v),
                                        width: 140,
                                      ),
                                      _BudgetCell(
                                        line.chartOfAccounts,
                                        (v) => setState(() =>
                                            line.chartOfAccounts = v),
                                        width: 160,
                                      ),
                                      _BudgetCell(
                                        line.accountCode,
                                        (v) => setState(
                                            () => line.accountCode = v),
                                        width: 120,
                                      ),
                                      _BudgetCell(
                                        line.amountK,
                                        (v) =>
                                            setState(() => line.amountK = v),
                                        width: 110,
                                      ),
                                      _BudgetCell(
                                        line.amountN,
                                        (v) =>
                                            setState(() => line.amountN = v),
                                        width: 110,
                                      ),
                                      Container(
                                        width: 90,
                                        alignment: Alignment.center,
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            top: BorderSide(
                                                color: Color(0xFFDDDDDD)),
                                            right: BorderSide(
                                                color: Color(0xFFDDDDDD)),
                                          ),
                                        ),
                                        child: TextButton(
                                          style: TextButton.styleFrom(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4),
                                            foregroundColor: Colors.white,
                                            backgroundColor: kcAccent,
                                            minimumSize: const Size(0, 0),
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              voucher.budgetLines
                                                  .removeAt(i);
                                            });
                                          },
                                          child: const Text(
                                            'Remove',
                                            style:
                                                TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: kcSuccess,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 15, vertical: 10),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              voucher.budgetLines.add(BudgetLine());
                            });
                          },
                          child: const Text('+ Add Budget Line'),
                        ),
                      ),
                    ],
                  ),

                  _buildSection(
                    title: 'BATCH HEADER DETAILS',
                    children: [
                      Row(
                        children: [
                          _buildTextField(
                            label: 'BATCH No.',
                            value: voucher.batchNo,
                            onChanged: (v) =>
                                setState(() => voucher.batchNo = v),
                          ),
                          _buildTextField(
                            label: 'JOURNAL No.',
                            value: voucher.journalNo,
                            onChanged: (v) =>
                                setState(() => voucher.journalNo = v),
                          ),
                          _buildTextField(
                            label: 'B/SHEET NO.',
                            value: voucher.bsheetNo,
                            onChanged: (v) =>
                                setState(() => voucher.bsheetNo = v),
                          ),
                        ],
                      ),
                    ],
                  ),

                  _buildSection(
                    title: 'Approval Details',
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          int cols = 4;
                          if (constraints.maxWidth < 1024) cols = 2;
                          if (constraints.maxWidth < 768) cols = 1;
                          return GridView.count(
                            shrinkWrap: true,
                            crossAxisCount: cols,
                            crossAxisSpacing: 15,
                            mainAxisSpacing: 15,
                            childAspectRatio: 1.6,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              _ApprovalBox(
                                title: 'PREPARED BY:',
                                nameValue: voucher.approvals.preparedBy,
                                onNameChanged: (v) => setState(
                                    () => voucher.approvals.preparedBy =
                                        v),
                                dateValue:
                                    voucher.approvals.preparedDate,
                                onDateChanged: (v) => setState(
                                    () => voucher
                                        .approvals.preparedDate = v),
                              ),
                              _ApprovalBox(
                                title: 'CHECKED BY:',
                                nameValue: voucher.approvals.checkedBy,
                                onNameChanged: (v) => setState(
                                    () => voucher.approvals.checkedBy =
                                        v),
                                dateValue: voucher.approvals.checkedDate,
                                onDateChanged: (v) => setState(
                                    () => voucher
                                        .approvals.checkedDate = v),
                              ),
                              _ApprovalBox(
                                title: 'AUTHORISED BY:',
                                nameValue: voucher.approvals.authorizedBy,
                                onNameChanged: (v) => setState(() =>
                                    voucher.approvals.authorizedBy = v),
                                dateValue:
                                    voucher.approvals.authorizedDate,
                                onDateChanged: (v) => setState(
                                    () => voucher.approvals
                                        .authorizedDate = v),
                              ),
                              _ApprovalBox(
                                title: 'APPROVED BY:',
                                nameValue: voucher.approvals.approvedBy,
                                onNameChanged: (v) => setState(
                                    () => voucher.approvals.approvedBy =
                                        v),
                                dateValue:
                                    voucher.approvals.approvedDate,
                                onDateChanged: (v) => setState(
                                    () => voucher
                                        .approvals.approvedDate = v),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),

                  _buildSection(
                    title: 'Receipt Details',
                    children: [
                      Row(
                        children: [
                          _buildTextField(
                            label: 'RECEIVED BY:',
                            value: voucher.receipt.receivedBy,
                            onChanged: (v) => setState(
                                () => voucher.receipt.receivedBy = v),
                          ),
                          _buildTextField(
                            label: 'NRC NO:',
                            value: voucher.receipt.nrcNo,
                            onChanged: (v) =>
                                setState(() => voucher.receipt.nrcNo = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'ADDRESS:',
                            maxLines: 2,
                            flex: 2,
                            value: voucher.receipt.address,
                            onChanged: (v) => setState(
                                () => voucher.receipt.address = v),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildTextField(
                            label: 'DATE:',
                            value: voucher.receipt.receivedDate,
                            onChanged: (v) => setState(
                                () => voucher.receipt.receivedDate = v),
                          ),
                          _buildTextField(
                            label: 'CONTACT:',
                            value: voucher.receipt.contact,
                            onChanged: (v) => setState(
                                () => voucher.receipt.contact = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Divider(
                                  thickness: 2,
                                  color: Color(0xFFDDDDDD),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'SIGNATURE:',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // === Action buttons, same text + order as HTML ===
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilledButton(
                        style: _primaryBtnStyle,
                        onPressed: _saveVoucher,
                        child: const Text('Save Voucher'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: _secondaryBtnStyle,
                        onPressed: _generatePdf,
                        child: const Text('Generate PDF'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: _secondaryBtnStyle,
                        onPressed: _exportVoucher,
                        child: const Text('Export (.json)'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: _secondaryBtnStyle,
                        onPressed: _importVoucher,
                        child: const Text('Import (.json)'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFDDDDDD)),
                    ),
                    child: const Text(
                      'NOTE: EFTA = ELECTRONIC FUNDS TRANSFER ADVICE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7F8C8D),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ================== Small widgets (table + approvals) ==================

class _BudgetHeaderCell extends StatelessWidget {
  final String label;
  final double width;

  const _BudgetHeaderCell(this.label, {this.width = 110});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: const BoxDecoration(
        color: kcPrimary,
        border: Border(
          right: BorderSide(color: Colors.white24),
          bottom: BorderSide(color: Colors.white24),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,               // keep "CHART OF ACCOUNTS" on ONE line
        softWrap: false,
        overflow: TextOverflow.fade,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BudgetCell extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final double width;

  const _BudgetCell(this.value, this.onChanged, {this.width = 110});

  @override
  Widget build(BuildContext context) {
    final controller = TextEditingController(text: value)
      ..selection =
          TextSelection.fromPosition(TextPosition(offset: value.length));

    return Container(
      width: width,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0xFFDDDDDD)),
          right: BorderSide(color: Color(0xFFDDDDDD)),
        ),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 11),
        decoration: const InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          border: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFEEEEEE)),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFEEEEEE)),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: kcSecondary),
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _ApprovalBox extends StatelessWidget {
  final String title;
  final String nameValue;
  final String dateValue;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onDateChanged;

  const _ApprovalBox({
    required this.title,
    required this.nameValue,
    required this.dateValue,
    required this.onNameChanged,
    required this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController(text: nameValue)
      ..selection =
          TextSelection.fromPosition(TextPosition(offset: nameValue.length));
    final dateController = TextEditingController(text: dateValue)
      ..selection =
          TextSelection.fromPosition(TextPosition(offset: dateValue.length));

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(5),
        border: const Border(
          left: BorderSide(color: kcSecondary, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: kcPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 2,
            color: const Color(0xFFDDDDDD),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: '',
              isDense: true,
            ),
            onChanged: onNameChanged,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: dateController,
            decoration: const InputDecoration(
              labelText: 'DATE:',
              isDense: true,
            ),
            onChanged: onDateChanged,
          ),
        ],
      ),
    );
  }
}
