import 'package:flutter/material.dart';

import '../../core/money.dart';

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.initial = '',
    this.options,
    this.money = false,
    this.optional = false,
    this.date = false,
    this.time = false,
    this.secret = false,
    this.helper,
    this.validator,
  });
  final String key, label, initial;
  final Map<String, String>? options;
  final bool money, optional, date, time, secret;
  final String? helper;
  final String? Function(String)? validator;
}

Future<bool> showEditor(
  BuildContext context, {
  required String title,
  String? description,
  required List<FieldSpec> fields,
  required Future<void> Function(Map<String, String>) onSave,
  String currency = 'TND',
  String saveLabel = 'Enregistrer',
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _Editor(
        title: title,
        description: description,
        fields: fields,
        onSave: onSave,
        currency: currency,
        saveLabel: saveLabel,
      ),
    ) ??
    false;

class _Editor extends StatefulWidget {
  const _Editor({
    required this.title,
    this.description,
    required this.fields,
    required this.onSave,
    required this.currency,
    required this.saveLabel,
  });
  final String title, currency, saveLabel;
  final String? description;
  final List<FieldSpec> fields;
  final Future<void> Function(Map<String, String>) onSave;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final f in widget.fields)
      f.key: TextEditingController(text: f.initial),
  };
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(FieldSpec field) async {
    final controller = _controllers[field.key]!;
    final initial = DateTime.tryParse(controller.text) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = field.time
        ? await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(initial),
          )
        : null;
    controller.text = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
    ).toIso8601String();
    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
        _controllers.map((k, v) => MapEntry(k, v.text.trim())),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error is FormatException ? error.message : 'Enregistrement impossible. Vérifiez les données (une valeur existe peut-être déjà).';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.description != null) ...[
                  Text(
                    widget.description!,
                    style: const TextStyle(fontSize: 12, height: 1.6),
                  ),
                  const SizedBox(height: 20),
                ],
                for (final field in widget.fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: field.options != null
                        ? DropdownButtonFormField<String>(
                            initialValue: field.initial.isEmpty
                                ? field.options!.keys.first
                                : field.initial,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: field.label,
                              helperText: field.helper,
                            ),
                            items: field.options!.entries
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e.key,
                                    child: Text(
                                      e.value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _busy
                                ? null
                                : (value) => _controllers[field.key]!.text =
                                      value ?? '',
                            validator: (_) => null,
                          )
                        : TextFormField(
                            controller: _controllers[field.key],
                            enabled: !_busy,
                            obscureText: field.secret,
                            readOnly: field.date,
                            onTap: field.date ? () => _pickDate(field) : null,
                            keyboardType: field.money
                                ? const TextInputType.numberWithOptions(
                                    decimal: true,
                                  )
                                : field.secret
                                ? TextInputType.number
                                : TextInputType.text,
                            decoration: InputDecoration(
                              labelText: field.label,
                              helperText: field.helper,
                              helperMaxLines: 3,
                              suffixIcon: field.date
                                  ? const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                    )
                                  : null,
                            ),
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty && !field.optional) {
                                return 'Ce champ est obligatoire.';
                              }
                              if (text.isEmpty) return null;
                              if (field.money) {
                                try {
                                  Money.parse(text, currency: widget.currency);
                                } on FormatException catch (e) {
                                  return e.message;
                                }
                              }
                              if (field.date &&
                                  DateTime.tryParse(text) == null) {
                                return 'Date invalide.';
                              }
                              return field.validator?.call(text);
                            },
                          ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.saveLabel),
        ),
      ],
    ),
  );
}

Future<void> showInformation(BuildContext context, String title, String body) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(body, style: const TextStyle(height: 1.6)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
