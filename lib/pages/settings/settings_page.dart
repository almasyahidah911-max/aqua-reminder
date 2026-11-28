import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format_helper.dart';
import '../../core/utils/network_error_helper.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/water_service.dart';
import '../../widgets/error_state_card.dart';

/// Halaman Pengaturan: target minum harian, info akun, dan tombol logout.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.onTargetUpdated,
    required this.onLogoutRequested,
  });

  final VoidCallback onTargetUpdated;
  final Future<void> Function() onLogoutRequested;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _authService = AuthService();
  final _waterService = WaterService();
  final _formKey = GlobalKey<FormState>();
  final _targetController = TextEditingController();

  static const List<int> _presetTargets = [1500, 2000, 2500, 3000];

  bool _isLoading = true;
  bool _isSaving = false;
  UserProfile? _profile;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _authService.getCurrentProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _targetController.text = profile.dailyTargetMl.toString();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = NetworkErrorHelper.toFriendlyMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveTarget(int targetMl) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _waterService.updateDailyTarget(targetMl);
      if (!mounted) return;
      setState(() {
        _profile = _profile?.copyWith(dailyTargetMl: targetMl);
        _targetController.text = targetMl.toString();
      });
      widget.onTargetUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Target harian hari ini diperbarui menjadi ${DateFormatHelper.formatMl(targetMl)} ml.',
          ),
          backgroundColor: AppTheme.darkBlue,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(NetworkErrorHelper.toFriendlyMessage(error)),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _handleManualSave() {
    if (!_formKey.currentState!.validate()) return;
    final parsed = int.parse(_targetController.text.trim());
    _saveTarget(parsed);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _profile == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryBlue),
      );
    }

    if (_errorMessage != null && _profile == null) {
      return ErrorStateCard(
        message: _errorMessage!,
        onRetry: _loadProfile,
      );
    }

    final profile = _profile!;
    final email = _authService.currentUser?.email ?? '-';
    final selectedTarget = int.tryParse(_targetController.text.trim());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.softBlue,
                  child: Text(
                    profile.nickname.isNotEmpty
                        ? profile.nickname[0].toUpperCase()
                        : 'A',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.nickname,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Target Minum Harian',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Perubahan target berlaku mulai hari ini dan tidak mengubah riwayat hari sebelumnya.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presetTargets.map((preset) {
                      final isSelected = selectedTarget == preset;
                      return ChoiceChip(
                        label: Text('${DateFormatHelper.formatMl(preset)} ml'),
                        selected: isSelected,
                        selectedColor: AppTheme.softBlue,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? AppTheme.darkBlue
                              : AppTheme.textPrimary,
                        ),
                        onSelected: _isSaving
                            ? null
                            : (_) {
                                setState(() {
                                  _targetController.text = preset.toString();
                                });
                              },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _targetController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Atau masukkan target manual',
                      hintText: 'Contoh: 2200',
                      suffixText: 'ml',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null) {
                        return 'Masukkan angka target yang valid.';
                      }
                      if (parsed < 500 || parsed > 10000) {
                        return 'Target harian harus antara 500 ml sampai 10.000 ml.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _handleManualSave,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan Target'),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: widget.onLogoutRequested,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            foregroundColor: AppTheme.errorRed,
            side: const BorderSide(color: AppTheme.errorRed),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar dari Akun'),
        ),
      ],
    );
  }
}
