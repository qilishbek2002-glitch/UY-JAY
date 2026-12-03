import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/regions.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'map_picker_screen.dart';
import 'tariff_screen.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});
  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _form = GlobalKey<FormState>();
  final _d = ListingDraft();
  final _phone = TextEditingController(text: '+998 ');
  final _price = TextEditingController();
  final _mpy = TextEditingController();
  final _street = TextEditingController();
  final _house = TextEditingController();
  final _desc = TextEditingController();

  @override
  void dispose() {
    for (final c in [_phone, _price, _mpy, _street, _house, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final left = 5 - _d.imagePaths.length;
    if (left <= 0) return;
    final picked = await ImagePicker().pickMultiImage(imageQuality: 75, maxWidth: 1600, maxHeight: 1600, limit: left);
    if (picked.isEmpty) return;
    setState(() => _d.imagePaths.addAll(picked.take(left).map((e) => e.path)));
  }

  Future<void> _pickMap() async {
    final p = await Navigator.of(context).push<LatLng>(MaterialPageRoute(
      builder: (_) => MapPickerScreen(initial: _d.lat == null ? null : LatLng(_d.lat!, _d.lng!)),
    ));
    if (p != null) setState(() => _d..lat = p.latitude..lng = p.longitude);
  }

  void _next() {
    if (_d.imagePaths.length < 3) {
      toast(context, context.trR('need_photos'));
      return;
    }
    if (!_form.currentState!.validate()) return;
    _d
      ..phone = _phone.text.trim()
      ..price = int.tryParse(_price.text.replaceAll(RegExp(r'\D'), '')) ?? 0
      ..mpy = _mpy.text.trim()
      ..street = _street.text.trim()
      ..houseNo = _house.text.trim()
      ..description = _desc.text.trim();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TariffScreen(draft: _d)));
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? context.trR('required_field') : null;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('new_listing'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SectionLabel('${context.tr('photos_hint')} · ${_d.imagePaths.length}/5'),
          SizedBox(
            height: 76,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (var i = 0; i < _d.imagePaths.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(File(_d.imagePaths[i]), width: 76, height: 76, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: () => setState(() => _d.imagePaths.removeAt(i)),
                        child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
              if (_d.imagePaths.length < 5)
                InkWell(
                  onTap: _addPhotos,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Brand.green, width: 1.5),
                    ),
                    child: const Icon(Icons.add_a_photo_outlined, color: Brand.green),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: user?.name ?? '',
            readOnly: true,
            decoration: InputDecoration(labelText: context.tr('full_name'), filled: true, fillColor: scheme.surfaceContainerHighest),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: context.tr('phone')),
            validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 9 ? context.trR('required_field') : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _d.kind,
                decoration: InputDecoration(labelText: context.tr('type')),
                items: [
                  DropdownMenuItem(value: 'sale', child: Text(context.tr('sale'))),
                  DropdownMenuItem(value: 'rent', child: Text(context.tr('rent'))),
                ],
                onChanged: (v) => setState(() => _d.kind = v ?? 'sale'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _d.rooms,
                decoration: InputDecoration(labelText: context.tr('rooms')),
                items: [for (var n = 1; n <= 10; n++) DropdownMenuItem(value: n, child: Text('$n'))],
                onChanged: (v) => setState(() => _d.rooms = v ?? 1),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextFormField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: context.tr('price_som'), hintText: '450000000'),
            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? context.trR('required_field') : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _d.district.isEmpty ? null : _d.district,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.tr('district')),
            items: [for (final d in kDistricts) DropdownMenuItem(value: d, child: Text(d))],
            onChanged: (v) => setState(() => _d.district = v ?? ''),
            validator: (v) => v == null ? context.trR('required_field') : null,
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _mpy, decoration: InputDecoration(labelText: context.tr('mpy')), validator: _req),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              flex: 3,
              child: TextFormField(controller: _street, decoration: InputDecoration(labelText: context.tr('street')), validator: _req),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextFormField(
                controller: _house,
                decoration: InputDecoration(labelText: context.tr('house_no'), hintText: '—'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickMap,
            icon: Icon(_d.lat == null ? Icons.location_on_outlined : Icons.check_circle, color: Brand.green),
            label: Text(context.tr(_d.lat == null ? 'mark_map' : 'map_marked')),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            minLines: 3,
            maxLines: 6,
            maxLength: 1500,
            decoration: InputDecoration(labelText: context.tr('description'), hintText: context.tr('desc_hint'), alignLabelWithHint: true),
          ),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _next, child: Text(context.tr('continue_tariff'))),
        ),
      ),
    );
  }
}
