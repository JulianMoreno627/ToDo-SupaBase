// lib/presentation/screens/add_task_screen.dart

import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:two_do/core/theme/app_colors.dart';
import 'package:two_do/features/repositories/task_repository.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _repository      = TaskRepository();
  final _titleController = TextEditingController();
  final _descController  = TextEditingController();

  String     _selectedCategory = 'Healthy';
  DateTime?  _selectedDate;      // ✅ null = no seleccionada (obligatoria)
  TimeOfDay? _selectedTime;
  bool       _isLoading        = false;
  bool       _isUploading      = false;

  // Errores de validación
  bool _titleError = false;
  bool _dateError  = false;

  // Archivo
  String?    _fileName;
  Uint8List? _fileBytes;

  static const _categories = [
    'Healthy', 'Design', 'Job', 'Education', 'Sport', 'More',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  String _fmtDate(DateTime d) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _fmtTime(TimeOfDay t) {
    final h       = t.hour;
    final period  = h >= 12 ? 'PM' : 'AM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final min     = t.minute.toString().padLeft(2, '0');
    return '$display:$min $period';
  }

  // ─── Date/Time picker ─────────────────────────────────────────────────────

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: _calendarTheme,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: _calendarTheme,
    );

    setState(() {
      _selectedDate = date;
      _selectedTime = time;
      _dateError    = false; // limpia el error al seleccionar
    });
  }

  Widget _calendarTheme(BuildContext ctx, Widget? child) {
    return Theme(
      data: ThemeData.light().copyWith(
        colorScheme: const ColorScheme.light(
          primary:   AppColors.primary,
          onPrimary: Colors.white,
          onSurface: AppColors.textDark,
        ),
      ),
      child: child!,
    );
  }

  // ─── File picker ──────────────────────────────────────────────────────────

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'pdf', 'doc', 'docx'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null) {
        _showSnack('No se pudo leer el archivo', Colors.orange);
        return;
      }

      setState(() {
        _fileName  = file.name;
        _fileBytes = file.bytes;
      });
    } catch (e) {
      _showSnack('Error al seleccionar archivo: $e', Colors.red);
    }
  }

  void _removeFile() => setState(() {
        _fileName  = null;
        _fileBytes = null;
      });

  // ─── Submit con validación ────────────────────────────────────────────────

  Future<void> _submit() async {
    final title = _titleController.text.trim();

    // ✅ Validación: título y fecha son obligatorios
    setState(() {
      _titleError = title.isEmpty;
      _dateError  = _selectedDate == null;
    });

    if (_titleError || _dateError) {
      _showSnack(
        _titleError && _dateError
            ? 'El título y la fecha son obligatorios'
            : _titleError
                ? 'Por favor ingresa un título'
                : 'Por favor selecciona una fecha',
        Colors.orange.shade700,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? fileUrl;

      if (_fileBytes != null && _fileName != null) {
        setState(() => _isUploading = true);
        fileUrl = await _repository.uploadFile(_fileBytes!, _fileName!);
        setState(() => _isUploading = false);
      }

      await _repository.addTask(
        title:         title,
        description:   _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        timeLabel:     _selectedTime != null ? _fmtTime(_selectedTime!) : null,
        category:      _selectedCategory,
        scheduledDate: _selectedDate!,
        fileUrl:       fileUrl,
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading   = false;
          _isUploading = false;
        });
        _showSnack('Error al guardar: $e', Colors.red.shade400);
      }
    }
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Etiqueta dinámica para la fecha
    String dateLabel;
    if (_selectedDate == null) {
      dateLabel = 'Select Date In Calendar';
    } else if (_selectedTime != null) {
      dateLabel = '${_fmtDate(_selectedDate!)}  •  ${_fmtTime(_selectedTime!)}';
    } else {
      dateLabel = _fmtDate(_selectedDate!);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Adding Task',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Task Title ─────────────────────────────────────────────────
            _buildTextInput(
              controller: _titleController,
              hint: 'Task Title',
              maxLines: 1,
              hasError: _titleError,
              onChanged: (_) {
                if (_titleError) setState(() => _titleError = false);
              },
            ),
            if (_titleError)
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 4),
                child: Text('El título es obligatorio',
                    style: TextStyle(color: Colors.red, fontSize: 12)),
              ),

            const SizedBox(height: 14),

            // ── Description ────────────────────────────────────────────────
            _buildTextInput(
              controller: _descController,
              hint: 'Description',
              trailing: '(Not Required)',
              maxLines: 4,
            ),

            const SizedBox(height: 14),

            // ── Select Date In Calendar ────────────────────────────────────
            _buildOptionRow(
              icon:     Icons.calendar_month_outlined,
              label:    dateLabel,
              onTap:    _pickDateTime,
              hasError: _dateError,
              // Si ya tiene fecha, muestra en texto oscuro
              labelColor: _selectedDate != null
                  ? AppColors.primary
                  : (_dateError ? Colors.red.shade600 : AppColors.primary),
            ),
            if (_dateError)
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 4),
                child: Text('La fecha es obligatoria',
                    style: TextStyle(color: Colors.red, fontSize: 12)),
              ),

            const SizedBox(height: 12),

            // ── Additional Files ───────────────────────────────────────────
            _buildFileRow(),

            if (_fileName != null) ...[
              const SizedBox(height: 10),
              _buildFilePreview(),
            ],

            const SizedBox(height: 28),

            // ── Choose Category ────────────────────────────────────────────
            const Text(
              'Choose Category',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _categories.map(_buildCategoryChip).toList(),
            ),

            const SizedBox(height: 36),

            // ── Confirm Adding ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: (_isLoading || _isUploading) ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primaryLight,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: (_isLoading || _isUploading)
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _isUploading
                                ? 'Subiendo archivo...'
                                : 'Guardando...',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 15),
                          ),
                        ],
                      )
                    : const Text(
                        'Confirm Adding',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ─── Widgets del formulario ───────────────────────────────────────────────

  Widget _buildTextInput({
    required TextEditingController controller,
    required String hint,
    String? trailing,
    required int maxLines,
    bool hasError = false,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasError ? Colors.red.shade300 : AppColors.border,
          width: hasError ? 1.5 : 1.0,
        ),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 15, color: AppColors.textDark),
        decoration: InputDecoration(
          hintText:    hint,
          hintStyle:   const TextStyle(
              color: AppColors.textGray, fontSize: 15),
          suffixText:  trailing,
          suffixStyle: const TextStyle(
              color: AppColors.textGray, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildOptionRow({
    required IconData     icon,
    required String       label,
    required VoidCallback onTap,
    bool   hasError  = false,
    Color? labelColor,
  }) {
    final bg = hasError
        ? Colors.red.shade50
        : AppColors.primaryLight;
    final iconColor = hasError ? Colors.red.shade400 : AppColors.primary;
    final chevronColor =
        hasError ? Colors.red.shade400 : AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: hasError
              ? Border.all(color: Colors.red.shade200)
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: labelColor ?? AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: chevronColor, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildFileRow() {
    return GestureDetector(
      onTap: _pickFile,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.add_circle_outline,
                color: AppColors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _fileName ?? 'Additional Files',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.primary, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildFilePreview() {
    final isImage = _fileName != null &&
        ((_fileName!.toLowerCase().endsWith('.jpg')) ||
            _fileName!.toLowerCase().endsWith('.jpeg') ||
            _fileName!.toLowerCase().endsWith('.png') ||
            _fileName!.toLowerCase().endsWith('.gif'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: isImage && _fileBytes != null
                ? Image.memory(_fileBytes!,
                    width: 50, height: 50, fit: BoxFit.cover)
                : Container(
                    width: 50,
                    height: 50,
                    color: AppColors.primary.withValues(alpha: 0.15),
                    child: const Icon(
                        Icons.insert_drive_file_outlined,
                        color: AppColors.primary,
                        size: 28),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fileName!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  isImage
                      ? 'Imagen lista para subir'
                      : 'Archivo listo para subir',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textMedium),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _removeFile,
            child: const Icon(Icons.close,
                color: AppColors.textMedium, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String label) {
    final selected = _selectedCategory == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : AppColors.checkboxBorder,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight:
                selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? Colors.white : AppColors.textMedium,
          ),
        ),
      ),
    );
  }
}