import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/widgets.dart';

/// Raise (or edit, while still open) a complaint on a past order: a short
/// description and an optional photo. The photo upload is a plain online
/// call (not queued offline, unlike the rider's proof photo): a complaint is
/// not time-critical the way a delivery tap is.
Future<void> showComplaintSheet(BuildContext context, Order order, {Complaint? existing}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ComplaintSheet(order: order, existing: existing),
);

class _ComplaintSheet extends StatefulWidget {
  const _ComplaintSheet({required this.order, this.existing});

  final Order order;
  final Complaint? existing;

  @override
  State<_ComplaintSheet> createState() => _ComplaintSheetState();
}

class _ComplaintSheetState extends State<_ComplaintSheet> {
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  String? _photoPath;
  bool _saving = false;
  String? _error;

  Future<void> _pickPhoto() async {
    try {
      final shot = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1280, maxHeight: 1280, imageQuality: 70);
      if (shot != null) setState(() => _photoPath = shot.path);
    } catch (_) {
      showSnack('Camera not available.');
    }
  }

  Future<void> _submit() async {
    final description = _description.text.trim();
    if (description.length < 3) return setState(() => _error = 'Say a little about what went wrong.');
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? photoUrl = widget.existing?.photoUrl;
      final path = _photoPath;
      if (path != null) {
        final sig = await getIt<FunctionsClient>().getUploadSignature(kind: 'complaint', refId: widget.order.id);
        final request = http.MultipartRequest('POST', sig.uploadUrl)
          ..fields.addAll(sig.formFields)
          ..files.add(await http.MultipartFile.fromPath('file', path));
        final response = await http.Response.fromStream(await request.send());
        if (response.statusCode != 200) throw Exception('Photo upload failed (${response.statusCode})');
        photoUrl = (jsonDecode(response.body) as Map<String, dynamic>)['secure_url'] as String;
      }
      await getIt<FunctionsClient>().raiseComplaint(orderId: widget.order.id, description: description, photoUrl: photoUrl);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack('Complaint sent. Our team will get back to you.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _saving = false;
      });
    }
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Raise a complaint', style: theme.textTheme.titleLarge),
          Text(formatIsoDate(widget.order.date, pattern: 'd MMMM'), style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedText)),
          const SizedBox(height: 16),
          TextField(
            controller: _description,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(labelText: 'What went wrong?', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          if (_photoPath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              child: Image.file(File(_photoPath!), height: 140, width: double.infinity, fit: BoxFit.cover),
            )
          else if (widget.existing?.photoUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
              child: Image.network(widget.existing!.photoUrl!, height: 140, width: double.infinity, fit: BoxFit.cover),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickPhoto,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(_photoPath == null ? 'Add a photo (optional)' : 'Retake photo'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTheme.buttonHeight)),
            child: _saving
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(widget.existing == null ? 'Send complaint' : 'Update complaint'),
          ),
        ],
      ),
    );
  }
}
