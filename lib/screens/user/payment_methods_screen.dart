import '../../core/routes/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bar_logo_widget.dart';
import '../../core/services/firebase_service.dart';
import '../../core/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  bool _isAddingPayment = false;
  String _selectedPaymentType = 'bank';
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> _paymentMethods = [];

  @override
  void initState() {
    super.initState();
    _loadPaymentMethods();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const AppBarLogoWidget(),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              AppNavigation.back(context, fallback: AppRoutesConst.profile),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => setState(() => _isAddingPayment = true),
          ),
        ],
      ),
      body: SafeArea(
        child: _isAddingPayment
            ? _buildAddPaymentForm(width)
            : _buildPaymentMethodsList(),
      ),
    );
  }

  Widget _buildPaymentMethodsList() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Methods',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _paymentMethods.isEmpty
                ? const Center(
                    child: Text(
                      'No payment methods added yet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: _paymentMethods.length,
                    itemBuilder: (context, index) {
                      final payment = _paymentMethods[index];
                      return _buildPaymentCard(payment, index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(Map<String, dynamic> payment, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: payment['isDefault']
              ? AppTheme.primaryColor
              : AppTheme.primaryColor.withOpacity(0.2),
          width: payment['isDefault'] ? 2 : 1,
        ),
      ),
      child: ListTile(
        leading: Icon(
          _iconFor(payment['type']),
          color: AppTheme.primaryColor,
          size: 28,
        ),
        title: Text(
          payment['name'],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          payment['details'],
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.grey),
          onSelected: (value) {
            if (value == 'delete') {
              _deletePayment(index);
            } else if (value == 'default') {
              _setAsDefault(index);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
                value: 'default', child: Text('Set as Default')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  Widget _buildAddPaymentForm(double width) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row(
              //   children: [
              //     IconButton(
              //       icon: const Icon(Icons.arrow_back),
              //       onPressed: () {
              //         setState(() => _isAddingPayment = false);
              //       },
              //     ),
              //     const Text(
              //       'Add Payment Method',
              //       style: TextStyle(
              //         color: Colors.white,
              //         fontSize: 20,
              //         fontWeight: FontWeight.bold,
              //       ),
              //     ),
              //   ],
              // ),
              const SizedBox(height: 24),

              Center(
                child: const Text(
                  'Select Payment Type',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Bank Transfer',
                        style: TextStyle(color: Colors.white)),
                    value: 'bank',
                    groupValue: _selectedPaymentType,
                    onChanged: (value) {
                      setState(() => _selectedPaymentType = value!);
                    },
                    activeColor: AppTheme.primaryColor,
                  ),
                  RadioListTile<String>(
                    title: const Text('Cash on Delivery',
                        style: TextStyle(color: Colors.white)),
                    value: 'cod',
                    groupValue: _selectedPaymentType,
                    onChanged: (value) {
                      setState(() => _selectedPaymentType = value!);
                    },
                    activeColor: AppTheme.primaryColor,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_selectedPaymentType == 'bank')
                _buildBankDetails()
              else
                _buildCODDetails(),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _savePaymentMethod,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Save Payment Method',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBankDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text('Bank Name: Meezan Bank',
              style: TextStyle(color: Colors.white, fontSize: 14)),
          SizedBox(height: 8),
          Text('Account Title: Adnan Baig',
              style: TextStyle(color: Colors.white, fontSize: 14)),
          SizedBox(height: 8),
          Text('IBAN: PK71MEZN0002250104778958',
              style: TextStyle(color: Colors.white, fontSize: 14)),
          SizedBox(height: 8),
          Text('Branch Code: 0225',
              style: TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildCODDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'With Cash on Delivery, you can pay for your order directly to the delivery person upon receiving your items.',
        style: TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
      ),
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'bank':
        return Icons.account_balance;
      case 'cod':
        return Icons.money;
      default:
        return Icons.credit_card;
    }
  }

  Future<void> _loadPaymentMethods() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.user?.uid;
    if (uid == null) return;

    try {
      final snapshot = await FirebaseService.usersCollection
          .doc(uid)
          .collection('paymentMethods')
          .get();
      if (!mounted) return;
      setState(() {
        _paymentMethods = snapshot.docs.map((d) => d.data()).toList();
      });
    } catch (_) {}
  }

  void _savePaymentMethod() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.user?.uid;
    if (uid == null) return;

    final newPayment = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'type': _selectedPaymentType,
      'name':
          _selectedPaymentType == 'bank' ? 'Bank Transfer' : 'Cash on Delivery',
      'details': _selectedPaymentType == 'bank'
          ? 'Meezan Bank - Adnan Baig'
          : 'Pay upon delivery',
      'isDefault': _paymentMethods.isEmpty,
    };

    await FirebaseService.usersCollection
        .doc(uid)
        .collection('paymentMethods')
        .doc(newPayment['id'] as String)
        .set(newPayment);

    setState(() {
      _paymentMethods.add(newPayment);
      _isAddingPayment = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment method added successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _deletePayment(int index) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.user?.uid;
    if (uid == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Delete Payment Method',
            style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this method?',
            style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              final id = _paymentMethods[index]['id'];
              await FirebaseService.usersCollection
                  .doc(uid)
                  .collection('paymentMethods')
                  .doc(id)
                  .delete();

              setState(() => _paymentMethods.removeAt(index));
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment method deleted successfully!'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _setAsDefault(int index) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.user?.uid;
    if (uid == null) return;

    setState(() {
      for (int i = 0; i < _paymentMethods.length; i++) {
        _paymentMethods[i]['isDefault'] = i == index;
      }
    });

    final coll =
        FirebaseService.usersCollection.doc(uid).collection('paymentMethods');

    for (final pm in _paymentMethods) {
      await coll.doc(pm['id']).set(pm, SetOptions(merge: true));
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Default payment method updated!'),
        backgroundColor: Colors.green,
      ),
    );
  }
}

// class PaymentMethodsScreen extends StatefulWidget {
//   const PaymentMethodsScreen({super.key});
//
//   @override
//   State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
// }
//
// class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _cardNumberController = TextEditingController();
//   final _expiryController = TextEditingController();
//   final _cvvController = TextEditingController();
//   final _cardNameController = TextEditingController();
//
//   List<Map<String, dynamic>> _paymentMethods = [];
//   @override
//   void initState() {
//     super.initState();
//     _loadPaymentMethods();
//   }
//
//
//   bool _isAddingPayment = false;
//   String _selectedPaymentType = 'card';
//
//   @override
//   void dispose() {
//     _cardNumberController.dispose();
//     _expiryController.dispose();
//     _cvvController.dispose();
//     _cardNameController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         backgroundColor: Colors.black,
//         foregroundColor: Colors.white,
//         elevation: 0,
//         toolbarHeight: 100,
//         title: const AppBarLogoWidget(),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back),
//           onPressed: () => context.go('/profile'),
//         ),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.add),
//             onPressed: () {
//               setState(() {
//                 _isAddingPayment = true;
//               });
//             },
//           ),
//         ],
//       ),
//       body: _isAddingPayment ? _buildAddPaymentForm() : _buildPaymentMethodsList(),
//     );
//   }
//
//   Widget _buildPaymentMethodsList() {
//     return Padding(
//       padding: const EdgeInsets.all(16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Payment Methods',
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 20,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 16),
//           Expanded(
//             child: ListView.builder(
//               itemCount: _paymentMethods.length,
//               itemBuilder: (context, index) {
//                 final payment = _paymentMethods[index];
//                 return _buildPaymentCard(payment, index);
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildPaymentCard(Map<String, dynamic> payment, int index) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: AppTheme.surfaceColor,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: payment['isDefault']
//               ? AppTheme.primaryColor
//               : AppTheme.primaryColor.withOpacity(0.2),
//           width: payment['isDefault'] ? 2 : 1,
//         ),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 50,
//             height: 50,
//             decoration: BoxDecoration(
//               color: AppTheme.primaryColor.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Icon(
//               _iconFor(payment['type'] as String),
//               color: AppTheme.primaryColor,
//               size: 24,
//             ),
//           ),
//           const SizedBox(width: 16),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Text(
//                       payment['name'],
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     if (payment['isDefault']) ...[
//                       const SizedBox(width: 8),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                         decoration: BoxDecoration(
//                           color: AppTheme.primaryColor,
//                           borderRadius: BorderRadius.circular(4),
//                         ),
//                         child: const Text(
//                           'DEFAULT',
//                           style: TextStyle(
//                             color: Colors.black,
//                             fontSize: 10,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   payment['details'],
//                   style: const TextStyle(
//                     color: Colors.grey,
//                     fontSize: 14,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           PopupMenuButton<String>(
//             icon: const Icon(Icons.more_vert, color: Colors.grey),
//             onSelected: (value) {
//               if (value == 'edit') {
//                 _editPayment(payment, index);
//               } else if (value == 'delete') {
//                 _deletePayment(index);
//               } else if (value == 'default') {
//                 _setAsDefault(index);
//               }
//             },
//             itemBuilder: (context) => [
//               const PopupMenuItem(
//                 value: 'edit',
//                 child: Text('Edit'),
//               ),
//               const PopupMenuItem(
//                 value: 'default',
//                 child: Text('Set as Default'),
//               ),
//               const PopupMenuItem(
//                 value: 'delete',
//                 child: Text('Delete'),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAddPaymentForm() {
//     return SingleChildScrollView(
//       padding: const EdgeInsets.all(16),
//       child: Form(
//         key: _formKey,
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 IconButton(
//                   icon: const Icon(Icons.arrow_back),
//                   onPressed: () {
//                     setState(() {
//                       _isAddingPayment = false;
//                     });
//                     _clearForm();
//                   },
//                 ),
//                 const Text(
//                   'Add Payment Method',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//
//             // Payment Type Selection
//             const Text(
//               'Payment Type',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 16,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//             const SizedBox(height: 12),
//             Row(
//               children: [
//                 Expanded(
//                   child: RadioListTile<String>(
//                     title: const Text('Credit/Debit Card', style: TextStyle(color: Colors.white)),
//                     value: 'card',
//                     groupValue: _selectedPaymentType,
//                     onChanged: (value) {
//                       setState(() {
//                         _selectedPaymentType = value!;
//                       });
//                     },
//                     activeColor: AppTheme.primaryColor,
//                   ),
//                 ),
//                 Expanded(
//                   child: RadioListTile<String>(
//                     title: const Text('Bank Transfer', style: TextStyle(color: Colors.white)),
//                     value: 'bank',
//                     groupValue: _selectedPaymentType,
//                     onChanged: (value) {
//                       setState(() {
//                         _selectedPaymentType = value!;
//                       });
//                     },
//                     activeColor: AppTheme.primaryColor,
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//
//             if (_selectedPaymentType == 'card') ...[
//               // Card Name Field
//               TextFormField(
//                 controller: _cardNameController,
//                 style: const TextStyle(color: Colors.white),
//                 decoration: const InputDecoration(
//                   labelText: 'Cardholder Name',
//                   labelStyle: TextStyle(color: Colors.grey),
//                   border: OutlineInputBorder(),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                 ),
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return 'Please enter cardholder name';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 16),
//
//               // Card Number Field
//               TextFormField(
//                 controller: _cardNumberController,
//                 style: const TextStyle(color: Colors.white),
//                 keyboardType: TextInputType.number,
//                 decoration: const InputDecoration(
//                   labelText: 'Card Number',
//                   labelStyle: TextStyle(color: Colors.grey),
//                   border: OutlineInputBorder(),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: Colors.grey),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: BorderSide(color: AppTheme.primaryColor),
//                   ),
//                 ),
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return 'Please enter card number';
//                   }
//                   if (value.length < 16) {
//                     return 'Please enter a valid card number';
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 16),
//
//               // Expiry and CVV Row
//               Row(
//                 children: [
//                   Expanded(
//                     child: TextFormField(
//                       controller: _expiryController,
//                       style: const TextStyle(color: Colors.white),
//                       decoration: const InputDecoration(
//                         labelText: 'MM/YY',
//                         labelStyle: TextStyle(color: Colors.grey),
//                         border: OutlineInputBorder(),
//                         enabledBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.grey),
//                         ),
//                         focusedBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: AppTheme.primaryColor),
//                         ),
//                       ),
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'Please enter expiry';
//                         }
//                         return null;
//                       },
//                     ),
//                   ),
//                   const SizedBox(width: 16),
//                   Expanded(
//                     child: TextFormField(
//                       controller: _cvvController,
//                       style: const TextStyle(color: Colors.white),
//                       keyboardType: TextInputType.number,
//                       decoration: const InputDecoration(
//                         labelText: 'CVV',
//                         labelStyle: TextStyle(color: Colors.grey),
//                         border: OutlineInputBorder(),
//                         enabledBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: Colors.grey),
//                         ),
//                         focusedBorder: OutlineInputBorder(
//                           borderSide: BorderSide(color: AppTheme.primaryColor),
//                         ),
//                       ),
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'Please enter CVV';
//                         }
//                         return null;
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ] else ...[
//               // Bank Transfer Information
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   color: AppTheme.surfaceColor,
//                   borderRadius: BorderRadius.circular(8),
//                   border: Border.all(
//                     color: AppTheme.primaryColor.withOpacity(0.3),
//                     width: 1,
//                   ),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       'Bank Transfer Details',
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                     _buildBankDetailRow('Bank Name', 'Meezan bank'),
//                     _buildBankDetailRow('Account Title', 'Adnan baig'),
//                     _buildBankDetailRow('Branch Address', 'Q Block DHA Phase 2 Branch LHR'),
//                     _buildBankDetailRow('IBAN', 'PK71MEZN0002250104778958'),
//                     _buildBankDetailRow('Branch Code', '0225'),
//                   ],
//                 ),
//               ),
//             ],
//             const SizedBox(height: 24),
//
//             // Save Button
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 onPressed: _savePaymentMethod,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: AppTheme.primaryColor,
//                   foregroundColor: Colors.black,
//                   padding: const EdgeInsets.symmetric(vertical: 12),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//                 child: const Text(
//                   'Save Payment Method',
//                   style: TextStyle(fontWeight: FontWeight.bold),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildBankDetailRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             label,
//             style: const TextStyle(
//               color: Colors.grey,
//               fontSize: 14,
//             ),
//           ),
//           Text(
//             value,
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 14,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   void _savePaymentMethod() {
//     final auth = Provider.of<AuthProvider>(context, listen: false);
//     final uid = auth.user?.uid;
//     if (uid == null) return;
//
//     if (_selectedPaymentType == 'card' && _formKey.currentState!.validate()) {
//       final newPayment = {
//         'id': DateTime.now().millisecondsSinceEpoch.toString(),
//         'type': 'card',
//         'name': '${_cardNameController.text} **** ${_cardNumberController.text.substring(_cardNumberController.text.length - 4)}',
//         'details': 'Expires ${_expiryController.text}',
//         'isDefault': _paymentMethods.isEmpty,
//       };
//
//       FirebaseService.usersCollection
//           .doc(uid)
//           .collection('paymentMethods')
//           .doc(newPayment['id'] as String)
//           .set(newPayment)
//           .then((_) {
//         setState(() {
//           _paymentMethods.add(newPayment);
//           _isAddingPayment = false;
//         });
//         _clearForm();
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Payment method saved successfully!'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       });
//     } else if (_selectedPaymentType == 'bank') {
//       final newPayment = {
//         'id': DateTime.now().millisecondsSinceEpoch.toString(),
//         'type': 'bank',
//         'name': 'Bank Transfer',
//         'details': 'Account ending in 7890',
//         'isDefault': _paymentMethods.isEmpty,
//       };
//
//       FirebaseService.usersCollection
//           .doc(uid)
//           .collection('paymentMethods')
//           .doc(newPayment['id'] as String)
//           .set(newPayment)
//           .then((_) {
//         setState(() {
//           _paymentMethods.add(newPayment);
//           _isAddingPayment = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Bank transfer method added!'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       });
//     }
//   }
//
//   void _editPayment(Map<String, dynamic> payment, int index) {
//     // TODO: Implement edit functionality
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Edit functionality coming soon!'),
//         backgroundColor: AppTheme.primaryColor,
//       ),
//     );
//   }
//
//   void _deletePayment(int index) {
//     final auth = Provider.of<AuthProvider>(context, listen: false);
//     final uid = auth.user?.uid;
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: AppTheme.surfaceColor,
//         title: const Text(
//           'Delete Payment Method',
//           style: TextStyle(color: Colors.white),
//         ),
//         content: const Text(
//           'Are you sure you want to delete this payment method?',
//           style: TextStyle(color: Colors.grey),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text(
//               'Cancel',
//               style: TextStyle(color: Colors.grey),
//             ),
//           ),
//           TextButton(
//             onPressed: () {
//               final id = _paymentMethods[index]['id'] as String;
//               if (uid != null) {
//                 FirebaseService.usersCollection
//                     .doc(uid)
//                     .collection('paymentMethods')
//                     .doc(id)
//                     .delete();
//               }
//               setState(() {
//                 _paymentMethods.removeAt(index);
//               });
//               Navigator.pop(context);
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(
//                   content: Text('Payment method deleted successfully!'),
//                   backgroundColor: Colors.red,
//                 ),
//               );
//             },
//             child: const Text(
//               'Delete',
//               style: TextStyle(color: Colors.red),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   void _setAsDefault(int index) {
//     final auth = Provider.of<AuthProvider>(context, listen: false);
//     final uid = auth.user?.uid;
//     setState(() {
//       for (int i = 0; i < _paymentMethods.length; i++) {
//         _paymentMethods[i]['isDefault'] = (i == index);
//       }
//     });
//     if (uid != null) {
//       final coll = FirebaseService.usersCollection
//           .doc(uid)
//           .collection('paymentMethods');
//       // Persist default flags
//       for (final pm in _paymentMethods) {
//         coll.doc(pm['id'] as String).set(pm, SetOptions(merge: true));
//       }
//     }
//
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Default payment method updated!'),
//         backgroundColor: AppTheme.primaryColor,
//       ),
//     );
//   }
//
//   void _clearForm() {
//     _cardNumberController.clear();
//     _expiryController.clear();
//     _cvvController.clear();
//     _cardNameController.clear();
//   }
//
//   // Helpers
//   IconData _iconFor(String type) {
//     switch (type) {
//       case 'bank':
//         return Icons.account_balance;
//       case 'card':
//       default:
//         return Icons.credit_card;
//     }
//   }
//
//   Future<void> _loadPaymentMethods() async {
//     final auth = Provider.of<AuthProvider>(context, listen: false);
//     final uid = auth.user?.uid;
//     if (uid == null) return;
//     try {
//       final snapshot = await FirebaseService.usersCollection
//           .doc(uid)
//           .collection('paymentMethods')
//           .get();
//       setState(() {
//         _paymentMethods = snapshot.docs
//             .map((d) => d.data() as Map<String, dynamic>)
//             .toList();
//       });
//     } catch (_) {
//       // ignore errors for now
//     }
//   }
// }
