import 'dart:io';
import 'dart:math'; // For random number generation
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show ByteData, Uint8List, rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart' show FuturePermissionStatusGetters, Permission, PermissionActions;

class BillPage extends StatefulWidget {
  final String categoryId;
  final String userId; // user identifier

  BillPage({required this.categoryId, required this.userId});

  @override
  _BillPageState createState() => _BillPageState();
}

class _BillPageState extends State<BillPage> {
  // User data controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _fatherNameController = TextEditingController();
  final TextEditingController _cnicController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();

  // Category data controllers (for title and payment)
  final TextEditingController _testNameController = TextEditingController();
  final TextEditingController _paymentController = TextEditingController();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchUserData();
    fetchCategoryData();
  }

  Future<void> fetchUserData() async {
    setState(() => isLoading = true);
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      if (userDoc.exists && userDoc.data() != null) {
        setState(() {
          _nameController.text = userDoc['name'] ?? '';
          _fatherNameController.text = userDoc['father'] ?? '';
          _cnicController.text = userDoc['cnic'] ?? '';
          _mobileController.text = userDoc['mobile'] ?? '';
        });
      }
    } catch (e) {
      print('Error fetching user data: $e');
    }
    setState(() => isLoading = false);
  }

  // Fetch category data (title and payment) using document ID.
  Future<void> fetchCategoryData() async {
    try {
      DocumentSnapshot categoryDoc = await FirebaseFirestore.instance
          .collection('categories')
          .doc(widget.categoryId)
          .get();
      if (categoryDoc.exists) {
        setState(() {
          _testNameController.text = categoryDoc['title'] ?? 'No Test Type';
          _paymentController.text = categoryDoc['payment']?.toString() ?? '0';
        });
      }
    } catch (e) {
      print('Error fetching category data: $e');
    }
  }

  // Generate a PDF with 4 fee slip copies split into pages with 2 copies per page.
  // A random 7-digit number is generated and used as the "Challan No".
  Future<void> _generateAndSavePDF() async {
    final pdf = pw.Document();
    // Generate a random 7-digit number.
    String generatedPSID = (1000000 + Random().nextInt(9000000)).toString();

    // Define the four copy types.
    final copies = ['Bank Copy', 'Office Copy', 'Student Copy', 'Finance Copy'];
    int copiesPerPage = 2;
    try {
      // Load the logo image from assets.
      final ByteData bytes = await rootBundle.load('asset/images/removebg.png');
      final Uint8List imageData = bytes.buffer.asUint8List();
      final pw.MemoryImage logo = pw.MemoryImage(imageData);

      // Group the copies into pages with 2 copies per page.
      for (int i = 0; i < copies.length; i += copiesPerPage) {
        final group = copies.sublist(
          i,
          (i + copiesPerPage) > copies.length ? copies.length : (i + copiesPerPage),
        );
        List<pw.Widget> rowChildren = [];
        if (group.length == 2) {
          rowChildren.add(
            pw.Expanded(
              child: pw.Padding(
                padding: pw.EdgeInsets.symmetric(horizontal: 10),
                child: buildCopySection(group[0], logo, generatedPSID),
              ),
            ),
          );
          // Insert a vertical divider.
          rowChildren.add(
            pw.Container(width: 2, color: PdfColors.grey),
          );
          rowChildren.add(
            pw.Expanded(
              child: pw.Padding(
                padding: pw.EdgeInsets.symmetric(horizontal: 10),
                child: buildCopySection(group[1], logo, generatedPSID),
              ),
            ),
          );
        } else {
          rowChildren.add(
            pw.Expanded(
              child: pw.Padding(
                padding: pw.EdgeInsets.symmetric(horizontal: 10),
                child: buildCopySection(group[0], logo, generatedPSID),
              ),
            ),
          );
        }
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            build: (pw.Context context) {
              return pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: rowChildren,
              );
            },
          ),
        );
      }
      await _saveAndOpenPDF(pdf);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating PDF: $e')));
    }
  }

  // Build one fee slip copy section. The psid parameter is the generated random number.
  pw.Widget buildCopySection(String copy, pw.MemoryImage logo, String psid) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header Section with logo.
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'BoK',
              style: pw.TextStyle(
                color: PdfColors.white,
                background: pw.BoxDecoration(color: PdfColors.black),
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Image(logo, width: 50),
          ],
        ),
        pw.Center(
          child: pw.Text('Bank Of Khyber',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Center(
          child: pw.Text('Main Branch KARAK',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Center(
          child: pw.Text('Khushal Khan Khattak University, Karak',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        ),
        pw.Center(
          child: pw.Text('Account Number: 2007573537',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 8),
        // Display the generated random PSID as the Challan Number.
        pw.Container(
          padding: pw.EdgeInsets.all(4),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey, width: 0.8),
          ),
          child: pw.Text(
            'Challan No : $psid',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('AppName:Quiz Time',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.normal)),
            pw.Text('Date : ____/___/____',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.normal)),
          ],
        ),
        pw.Divider(),
        // Fee details section.
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('Field',
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('Value',
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
            pw.Divider(color: PdfColors.grey600),
            pw.Text('Student Name :     ${_nameController.text}'),
            pw.Divider(color: PdfColors.grey),
            pw.Text('Father Name  :     ${_fatherNameController.text}'),
            pw.Divider(color: PdfColors.grey),
            pw.Text('CNIC NO      :     ${_cnicController.text}'),
            pw.Divider(color: PdfColors.grey),
            pw.Text('Mobile No    :     ${_mobileController.text}'),
            pw.Divider(color: PdfColors.grey),
            pw.Text('Test Name    :     ${_testNameController.text}'),
            pw.Divider(color: PdfColors.black),
          ],
        ),
        pw.SizedBox(height: 7),
        pw.Text('Payment Rs : ${_paymentController.text}',
            style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                background: pw.BoxDecoration(color: PdfColors.black))),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          children: [
            pw.Text('Depositor Sign',
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    decoration: pw.TextDecoration.underline)),
            pw.Text('Receiver Sign',
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    decoration: pw.TextDecoration.underline)),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Divider(),
        pw.Text('Authorized Signatures with Stamp',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.normal)),
        pw.SizedBox(height: 5),
        pw.Text(copy,
              style: pw.TextStyle(
                  fontSize: 14,
                  color: PdfColors.white,
                  background: pw.BoxDecoration(
                    color: PdfColors.black,
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                  fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  Future<void> _saveAndOpenPDF(pw.Document pdf) async {
    try {
      if (await Permission.storage.request().isGranted ||
          await Permission.manageExternalStorage.request().isGranted) {
        final directory = await getApplicationDocumentsDirectory();
        final filePath = "${directory.path}/Student Fee.pdf";
        final file = File(filePath);
        await file.writeAsBytes(await pdf.save());
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF Saved at: $filePath')));
        await OpenFile.open(filePath);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Storage permission not granted')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error generating PDF: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {

    //==========================================================================================//
    //                                 Set the Design                                           //
    //==========================================================================================//

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Student Test Fee', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.black54,
        elevation: 1,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          Padding(
            padding: EdgeInsets.all(16.0),
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 20,),
                  Text('first add your personal detail, then generate Pdf',style: TextStyle(
                    fontSize: 16,fontWeight: FontWeight.w700,color: Colors.white54
                  ),),
                  const SizedBox(height: 20),
                  TextField(
                    readOnly: true,
                    style: TextStyle(color: Colors.white),
                    controller: _nameController,
                    decoration: InputDecoration(
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.white54
                        )
                      ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        )
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    readOnly: true,
                    style: TextStyle(color: Colors.white),
                    controller: _fatherNameController,
                    decoration: InputDecoration(
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        )
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    readOnly: true,
                    style: TextStyle(color: Colors.white),
                    controller: _cnicController,
                    decoration: InputDecoration(
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        )
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    readOnly: true,
                    style: TextStyle(color: Colors.white),
                    controller: _mobileController,
                    decoration: InputDecoration(
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        )
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    readOnly: true,
                    style: TextStyle(color: Colors.white),
                    controller: _paymentController,
                    decoration: InputDecoration(
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: Colors.white54
                            )
                        )
                    ),
                  ),
                  const SizedBox(height: 5),
                  // _buildTextField(_nameController, 'Name', readOnly: true),
                  // _buildTextField(_fatherNameController, "Father's Name", readOnly: true),
                  // _buildTextField(_cnicController, 'CNIC No.', readOnly: true),
                  // _buildTextField(_mobileController, 'Mobile No.', readOnly: true),
                  // _buildTextField(_testNameController, 'Test Name', readOnly: true),
                  // _buildTextField(_paymentController, 'Payment', readOnly: true),
                  SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _generateAndSavePDF,
                    child: Text('Generate & Download PDF'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool readOnly = false}) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white),
      ),
    );
  }
}
