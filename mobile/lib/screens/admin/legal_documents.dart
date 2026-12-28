import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/api_service.dart';
import '../../core/utils/image_url.dart';
import '../../services/cloudinary_service.dart';

final _nit = RegExp(r'^[0-9]{6,10}(-[0-9])?$');

String? nitError(String? value) =>
    _nit.hasMatch((value ?? '').replaceAll(RegExp(r'[.\s]'), ''))
        ? null
        : 'Escribe un NIT válido, por ejemplo 900123456-7';

/// Expediente legal. Solo lo consultan el propietario y quienes aprueban.
/// Usa siempre el [venue] con el que se creó: cambiar de local crea otro formulario.
class LegalDocuments extends StatefulWidget {
  LegalDocuments({required this.venue, required this.status})
      : super(key: ValueKey('legal-$venue'));
  final String venue, status;
  @override
  State<LegalDocuments> createState() => _LegalDocumentsState();
}

class _LegalDocumentsState extends State<LegalDocuments> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _tax = TextEditingController();
  String? _url, _notice;
  XFile? _file;
  Uint8List? _preview;
  bool _loading = true, _busy = false, _failed = false, _saved = false;
  String get _path => '/business/${widget.venue}/legal';
  bool get _locked =>
      _saved && const ['activo', 'suspendido'].contains(widget.status);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _tax.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = (await ApiService().dio.get(_path)).data as Map;
      if (!mounted) return;
      setState(() {
        _saved = data.isNotEmpty;
        _name.text = data['businessName'] ?? '';
        _tax.text = data['taxId'] ?? '';
        _url = data['documentUrl'];
        _loading = _failed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _pick() async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() {
        _file = file;
        _preview = bytes;
      });
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_file == null && _url == null) {
      setState(() => _notice = 'Adjunta la imagen del documento.');
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      if (_file != null) {
        _url = await CloudinaryService.uploadImageXFile(_file!);
        _file = null;
      }
      await ApiService().dio.put(_path, data: {
        'businessName': _name.text.trim(),
        'taxId': _tax.text.trim(),
        'documentUrl': _url,
      });
      _saved = true;
      _notice = widget.status == 'borrador'
          ? 'Documentación guardada. Guarda la información del local para reenviar la solicitud.'
          : 'Documentación guardada.';
    } on DioException catch (error) {
      final data = error.response?.data;
      _notice = data is Map && data['message'] is String
          ? data['message']
          : 'No se guardó la documentación. Revisa tu conexión.';
    } catch (_) {
      _notice = 'No se pudo subir la imagen del documento.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
              key: _form,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Documentación legal',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    const Text(
                        'Es obligatoria para aprobar el local. Solo la ven tú y el equipo que revisa la solicitud.'),
                    if (_loading)
                      const LinearProgressIndicator()
                    else if (_failed)
                      TextButton(
                          onPressed: _load,
                          child: const Text(
                              'No se pudo consultar la documentación. Reintentar'))
                    else ...[
                      if (_locked)
                        const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                                'Documentación aprobada. Para cambiarla, escribe a Soporte.')),
                      TextFormField(
                          controller: _name,
                          enabled: !_locked && !_busy,
                          maxLength: 150,
                          decoration:
                              const InputDecoration(labelText: 'Razón social *'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Escribe la razón social'
                              : null),
                      TextFormField(
                          controller: _tax,
                          enabled: !_locked && !_busy,
                          decoration: const InputDecoration(
                              labelText: 'NIT *', hintText: '900123456-7'),
                          validator: nitError),
                      const SizedBox(height: 12),
                      if (_preview != null)
                        Image.memory(_preview!, height: 160)
                      else if (_url != null)
                        Image.network(displayImage(_url!, 320),
                            height: 160,
                            errorBuilder: (_, __, ___) =>
                                const Text('Imagen no disponible')),
                      if (!_locked)
                        Wrap(spacing: 12, runSpacing: 8, children: [
                          OutlinedButton.icon(
                              onPressed: _busy ? null : _pick,
                              icon: const Icon(Icons.upload_file),
                              label: Text(_url == null && _preview == null
                                  ? 'Adjuntar imagen del documento'
                                  : 'Cambiar imagen')),
                          FilledButton(
                              onPressed: _busy ? null : _save,
                              child: Text(_busy
                                  ? 'Guardando…'
                                  : 'Guardar documentación')),
                        ]),
                    ],
                    if (_notice != null)
                      Semantics(liveRegion: true, child: Text(_notice!)),
                  ]))));
}
