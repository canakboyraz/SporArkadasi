import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/activity_provider.dart';

class CreateActivityScreen extends ConsumerStatefulWidget {
  const CreateActivityScreen({super.key});

  @override
  ConsumerState<CreateActivityScreen> createState() => _CreateActivityScreenState();
}

class _CreateActivityScreenState extends ConsumerState<CreateActivityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedSport;
  String _selectedSkillLevel = AppConstants.skillLevels[0];
  String _selectedGender = AppConstants.genders[2]; // Karma
  DateTime _selectedDateTime = DateTime.now().add(const Duration(hours: 2));
  int _maxParticipants = 4;

  // Konum (basit örnek - gerçekte GPS veya harita kullanılır)
  double _latitude = 41.0082;
  double _longitude = 28.9784;

  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
      );

      if (time != null) {
        setState(() {
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _createActivity() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSport == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bir spor türü seçin'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final service = ref.read(activityServiceProvider);
      await service.createActivity(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        sportType: _selectedSport!,
        skillLevel: _selectedSkillLevel,
        genderPreference: _selectedGender,
        dateTime: _selectedDateTime,
        latitude: _latitude,
        longitude: _longitude,
        locationName: _locationController.text.trim(),
        maxParticipants: _maxParticipants,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aktivite başarıyla oluşturuldu'),
            backgroundColor: AppTheme.secondaryColor,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMMM yyyy, HH:mm', 'tr_TR');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aktivite Oluştur'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Başlık
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Aktivite Başlığı',
                    hintText: 'Örn: Cumartesi Tenis Maçı',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Başlık gerekli';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Açıklama
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Açıklama',
                    hintText: 'Aktivite hakkında bilgi verin',
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Açıklama gerekli';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Spor türü
                Text(
                  'Spor Türü',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.sportTypes.map((sport) {
                    final isSelected = _selectedSport == sport;
                    return FilterChip(
                      label: Text(sport),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedSport = selected ? sport : null;
                        });
                      },
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimaryColor,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // Seviye
                Text(
                  'Seviye',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: AppConstants.skillLevels.map((level) {
                    return ChoiceChip(
                      label: Text(level),
                      selected: _selectedSkillLevel == level,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedSkillLevel = level);
                        }
                      },
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedSkillLevel == level
                            ? Colors.white
                            : AppTheme.textPrimaryColor,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // Cinsiyet tercihi
                Text(
                  'Cinsiyet Tercihi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: AppConstants.genders.map((gender) {
                    return ChoiceChip(
                      label: Text(gender),
                      selected: _selectedGender == gender,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedGender = gender);
                        }
                      },
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedGender == gender
                            ? Colors.white
                            : AppTheme.textPrimaryColor,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // Tarih ve saat
                Text(
                  'Tarih ve Saat',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _selectDateTime,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.textLightColor.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                        const SizedBox(width: 12),
                        Text(
                          dateFormat.format(_selectedDateTime),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Konum
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Konum',
                    hintText: 'Örn: Maçka Parkı, Beşiktaş',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Konum gerekli';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Maksimum katılımcı
                Text(
                  'Maksimum Katılımcı: $_maxParticipants',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Slider(
                  value: _maxParticipants.toDouble(),
                  min: 2,
                  max: 20,
                  divisions: 18,
                  label: _maxParticipants.toString(),
                  onChanged: (value) {
                    setState(() => _maxParticipants = value.toInt());
                  },
                ),

                const SizedBox(height: 32),

                // Oluştur butonu
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createActivity,
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Aktivite Oluştur'),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
