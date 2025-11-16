// lib/models.dart

class Voucher {
  String commitmentRef;
  String voucherNo;
  String payee;
  String date;
  String purchaseOrder;
  String invoiceNo;
  String chequeNo;
  String description;
  String amountInWords;
  String bankName;
  String accountNo;

  List<BudgetLine> budgetLines;

  String batchNo;
  String journalNo;
  String bsheetNo;

  Approvals approvals;
  Receipt receipt;

  Voucher({
    required this.commitmentRef,
    required this.voucherNo,
    required this.payee,
    required this.date,
    required this.purchaseOrder,
    required this.invoiceNo,
    required this.chequeNo,
    required this.description,
    required this.amountInWords,
    required this.bankName,
    required this.accountNo,
    required this.budgetLines,
    required this.batchNo,
    required this.journalNo,
    required this.bsheetNo,
    required this.approvals,
    required this.receipt,
  });

  // ---------- JSON helpers ----------

  factory Voucher.fromJson(Map<String, dynamic> json) {
    return Voucher(
      commitmentRef: json['commitmentRef'] as String? ?? '',
      voucherNo: json['voucherNo'] as String? ?? '',
      payee: json['payee'] as String? ?? '',
      date: json['date'] as String? ?? '',
      purchaseOrder: json['purchaseOrder'] as String? ?? '',
      invoiceNo: json['invoiceNo'] as String? ?? '',
      chequeNo: json['chequeNo'] as String? ?? '',
      description: json['description'] as String? ?? '',
      amountInWords: json['amountInWords'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      accountNo: json['accountNo'] as String? ?? '',
      budgetLines: (json['budgetLines'] as List<dynamic>? ?? [])
          .map((e) => BudgetLine.fromJson(e as Map<String, dynamic>))
          .toList(),
      batchNo: json['batchNo'] as String? ?? '',
      journalNo: json['journalNo'] as String? ?? '',
      bsheetNo: json['bsheetNo'] as String? ?? '',
      approvals: Approvals.fromJson(
        (json['approvals'] as Map<String, dynamic>? ?? {}),
      ),
      receipt: Receipt.fromJson(
        (json['receipt'] as Map<String, dynamic>? ?? {}),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commitmentRef': commitmentRef,
      'voucherNo': voucherNo,
      'payee': payee,
      'date': date,
      'purchaseOrder': purchaseOrder,
      'invoiceNo': invoiceNo,
      'chequeNo': chequeNo,
      'description': description,
      'amountInWords': amountInWords,
      'bankName': bankName,
      'accountNo': accountNo,
      'budgetLines': budgetLines.map((b) => b.toJson()).toList(),
      'batchNo': batchNo,
      'journalNo': journalNo,
      'bsheetNo': bsheetNo,
      'approvals': approvals.toJson(),
      'receipt': receipt.toJson(),
    };
  }
}

class BudgetLine {
  String organisation;
  String head;
  String dept;
  String unit;
  String program;
  String subProgram;
  String commitmentItem;
  String chartOfAccounts;
  String accountCode;
  String amountK;
  String amountN;

  BudgetLine({
    this.organisation = '',
    this.head = '',
    this.dept = '',
    this.unit = '',
    this.program = '',
    this.subProgram = '',
    this.commitmentItem = '',
    this.chartOfAccounts = '',
    this.accountCode = '',
    this.amountK = '',
    this.amountN = '',
  });

  factory BudgetLine.fromJson(Map<String, dynamic> json) {
    return BudgetLine(
      organisation: json['organisation'] as String? ?? '',
      head: json['head'] as String? ?? '',
      dept: json['dept'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      program: json['program'] as String? ?? '',
      subProgram: json['subProgram'] as String? ?? '',
      commitmentItem: json['commitmentItem'] as String? ?? '',
      chartOfAccounts: json['chartOfAccounts'] as String? ?? '',
      accountCode: json['accountCode'] as String? ?? '',
      amountK: json['amountK'] as String? ?? '',
      amountN: json['amountN'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'organisation': organisation,
      'head': head,
      'dept': dept,
      'unit': unit,
      'program': program,
      'subProgram': subProgram,
      'commitmentItem': commitmentItem,
      'chartOfAccounts': chartOfAccounts,
      'accountCode': accountCode,
      'amountK': amountK,
      'amountN': amountN,
    };
  }
}

class Approvals {
  String preparedBy;
  String preparedDate;
  String checkedBy;
  String checkedDate;
  String authorizedBy;
  String authorizedDate;
  String approvedBy;
  String approvedDate;

  Approvals({
    this.preparedBy = '',
    this.preparedDate = '',
    this.checkedBy = '',
    this.checkedDate = '',
    this.authorizedBy = '',
    this.authorizedDate = '',
    this.approvedBy = '',
    this.approvedDate = '',
  });

  factory Approvals.fromJson(Map<String, dynamic> json) {
    return Approvals(
      preparedBy: json['preparedBy'] as String? ?? '',
      preparedDate: json['preparedDate'] as String? ?? '',
      checkedBy: json['checkedBy'] as String? ?? '',
      checkedDate: json['checkedDate'] as String? ?? '',
      authorizedBy: json['authorizedBy'] as String? ?? '',
      authorizedDate: json['authorizedDate'] as String? ?? '',
      approvedBy: json['approvedBy'] as String? ?? '',
      approvedDate: json['approvedDate'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'preparedBy': preparedBy,
      'preparedDate': preparedDate,
      'checkedBy': checkedBy,
      'checkedDate': checkedDate,
      'authorizedBy': authorizedBy,
      'authorizedDate': authorizedDate,
      'approvedBy': approvedBy,
      'approvedDate': approvedDate,
    };
  }
}

class Receipt {
  String receivedBy;
  String nrcNo;
  String address;
  String receivedDate;
  String contact;

  Receipt({
    this.receivedBy = '',
    this.nrcNo = '',
    this.address = '',
    this.receivedDate = '',
    this.contact = '',
  });

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      receivedBy: json['receivedBy'] as String? ?? '',
      nrcNo: json['nrcNo'] as String? ?? '',
      address: json['address'] as String? ?? '',
      receivedDate: json['receivedDate'] as String? ?? '',
      contact: json['contact'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'receivedBy': receivedBy,
      'nrcNo': nrcNo,
      'address': address,
      'receivedDate': receivedDate,
      'contact': contact,
    };
  }
}

// =================== Top-level helpers used in voucher_screen.dart ===================

// Convert Voucher -> Map (for export)
Map<String, dynamic> voucherToJson(Voucher voucher) => voucher.toJson();

// Convert Map -> Voucher (for import)
Voucher voucherFromJson(Map<String, dynamic> json) => Voucher.fromJson(json);

// Create a new empty voucher (payment voucher no. like KAS-YYMMDD-XXXX)
Voucher emptyVoucher() {
  final now = DateTime.now();
  final year = now.year.toString().substring(2); // last 2 digits
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  final timePart = now.millisecondsSinceEpoch.toString().substring(9); // last 4-ish digits
  final voucherNo = 'KAS-$year$month$day-$timePart';

  final dateString = '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  return Voucher(
    commitmentRef: '',
    voucherNo: voucherNo,
    payee: '',
    date: dateString, // HTML version uses <input type="date">
    purchaseOrder: '',
    invoiceNo: '',
    chequeNo: '',
    description: '',
    amountInWords: '',
    bankName: '',
    accountNo: '',
    budgetLines: [BudgetLine()],
    batchNo: '',
    journalNo: '',
    bsheetNo: '',
    approvals: Approvals(),
    receipt: Receipt(),
  );
}
