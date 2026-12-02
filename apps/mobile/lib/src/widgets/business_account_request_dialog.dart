import 'package:material_ui/material_ui.dart';

class BusinessAccountRequestDialog extends StatefulWidget {
  const BusinessAccountRequestDialog({super.key});

  @override
  State<BusinessAccountRequestDialog> createState() =>
      _BusinessAccountRequestDialogState();
}

class _BusinessAccountRequestDialogState
    extends State<BusinessAccountRequestDialog> {
  final _businessName = TextEditingController();

  @override
  void dispose() {
    _businessName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Richiedi account attività'),
      content: TextField(
        controller: _businessName,
        autofocus: true,
        maxLength: 160,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nome attività o associazione',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(_businessName.text.trim()),
          child: const Text('Invia richiesta'),
        ),
      ],
    );
  }
}
