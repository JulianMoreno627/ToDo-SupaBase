// lib/presentation/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:two_do/core/theme/app_colors.dart';
import 'package:two_do/features/models/task_model.dart';
import 'package:two_do/features/repositories/task_repository.dart';
import 'package:two_do/presentation/widgets/task_card.dart';
import 'package:two_do/presentation/screens/add_task_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repository = TaskRepository();
  List<TaskModel> _todayTasks  = [];
  List<TaskModel> _weeklyTasks = [];
  bool _isLoading = true;
  int  _navIndex  = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  // ─── Datos ────────────────────────────────────────────────────────────────

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final today  = await _repository.getTodayTasks();
      final weekly = await _repository.getWeeklyTasks();
      if (mounted) {
        setState(() {
          _todayTasks  = today;
          _weeklyTasks = weekly;
          _isLoading   = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error al cargar tareas: $e');
      }
    }
  }

  Future<void> _toggleTask(TaskModel task) async {
    try {
      await _repository.toggleTask(task.id, !task.isCompleted);
      await _loadAll();
    } catch (e) {
      _showError('Error: $e');
    }
  }

  Future<void> _deleteTask(String id) async {
    try {
      await _repository.deleteTask(id);
      await _loadAll();
    } catch (e) {
      _showError('Error: $e');
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade400),
    );
  }

  // ─── Computed ─────────────────────────────────────────────────────────────

  int get todayCompleted  => _todayTasks.where((t) => t.isCompleted).length;
  int get weeklyCompleted => _weeklyTasks.where((t) => t.isCompleted).length;
  int get weeklyPending   => _weeklyTasks.where((t) => !t.isCompleted).length;

  double get weeklyProgress =>
      _weeklyTasks.isEmpty ? 0.0 : weeklyCompleted / _weeklyTasks.length;
  double get todayProgress =>
      _todayTasks.isEmpty ? 0.0 : todayCompleted / _todayTasks.length;

  // ─── Vistas por tab ───────────────────────────────────────────────────────

  Widget _buildCurrentView() {
    switch (_navIndex) {
      case 1:
        return _buildAllTasksView();
      case 2:
        return _buildStatsView();
      default:
        return _buildHomeView();
    }
  }

  // ─── Build principal ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ Fondo gris claro igual al diseño — sin barra verde
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : RefreshIndicator(
                onRefresh: _loadAll,
                color: AppColors.primary,
                child: _buildCurrentView(),
              ),
      ),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  // ─── Vista Home (tab 0) ───────────────────────────────────────────────────

  Widget _buildHomeView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        // ── Weekly card ─────────────────────────────────────────────────────
        _buildWeeklyCard(),

        const SizedBox(height: 28),

        // ── Today Tasks header ──────────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Today Tasks',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            Text(
              '$todayCompleted of ${_todayTasks.length}',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textMedium,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── Barra de progreso ───────────────────────────────────────────────
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: todayProgress),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOut,
          builder: (_, value, __) => ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 9,
              backgroundColor: const Color(0xFFDDDDDD),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // ── Lista de tareas ─────────────────────────────────────────────────
        if (_todayTasks.isEmpty)
          _buildEmptyState()
        else
          ..._todayTasks.map(
            (task) => TaskCard(
              task:     task,
              onToggle: () => _toggleTask(task),
              onDelete: () => _deleteTask(task.id),
            ),
          ),

        const SizedBox(height: 20),
      ],
    );
  }

  // ─── Vista All Tasks (tab 1) ──────────────────────────────────────────────

  Widget _buildAllTasksView() {
    final all = [..._todayTasks, ..._weeklyTasks]
        .fold<List<TaskModel>>([], (acc, t) {
      if (!acc.any((e) => e.id == t.id)) acc.add(t);
      return acc;
    });

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        const Text(
          'All Tasks',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 16),
        if (all.isEmpty)
          _buildEmptyState()
        else
          ...all.map(
            (task) => TaskCard(
              task:     task,
              onToggle: () => _toggleTask(task),
              onDelete: () => _deleteTask(task.id),
            ),
          ),
      ],
    );
  }

  // ─── Vista Stats (tab 2) ──────────────────────────────────────────────────

  Widget _buildStatsView() {
    final total     = _weeklyTasks.length;
    final completed = weeklyCompleted;
    final pending   = weeklyPending;
    final pct       = total == 0 ? 0 : ((completed / total) * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        const Text(
          'Weekly Stats',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 24),

        // Círculo grande
        Center(
          child: SizedBox(
            width: 160,
            height: 160,
            child: CustomPaint(
              painter: CircularProgressPainter(
                progress:    weeklyProgress,
                color:       AppColors.primary,
                trackColor:  AppColors.primaryLight,
                strokeWidth: 14,
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const Text(
                      'completado',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textMedium),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 32),

        // Cards de stats
        Row(
          children: [
            Expanded(
              child: _statCard(
                label: 'Completadas',
                value: '$completed',
                color: AppColors.primary,
                bg:    AppColors.primaryLight,
                icon:  Icons.check_circle_outline,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _statCard(
                label: 'Pendientes',
                value: '$pending',
                color: AppColors.badgeAltText,
                bg:    AppColors.badgeAlt,
                icon:  Icons.radio_button_unchecked,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        _statCard(
          label: 'Total esta semana',
          value: '$total',
          color: AppColors.textDark,
          bg:    Colors.white,
          icon:  Icons.list_alt_outlined,
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required Color  color,
    required Color  bg,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMedium)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Weekly card ──────────────────────────────────────────────────────────

  Widget _buildWeeklyCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Círculo de progreso
          SizedBox(
            width: 86,
            height: 86,
            child: CustomPaint(
              painter: CircularProgressPainter(
                progress:    weeklyProgress,
                color:       AppColors.primary,
                trackColor:  AppColors.primaryLight,
                strokeWidth: 9,
              ),
              child: Center(
                child: Text(
                  '${(weeklyProgress * 100).toInt()}%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 20),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título + flecha
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Weekly Tasks',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _navIndex = 2),
                      child: const Icon(Icons.arrow_forward,
                          size: 18, color: AppColors.textMedium),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Badges completadas / pendientes
                Row(
                  children: [
                    _badge('$weeklyCompleted',
                        AppColors.primaryLight, AppColors.primary),
                    const SizedBox(width: 10),
                    _badge('$weeklyPending',
                        AppColors.badgeAlt, AppColors.badgeAltText),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 50),
      child: Column(
        children: [
          Icon(Icons.task_alt_outlined,
              size: 70, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Sin tareas para hoy',
              style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 17,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text('Presiona + para agregar una tarea',
              style: TextStyle(
                  color: Colors.grey.shade400, fontSize: 14)),
        ],
      ),
    );
  }

  // ─── Nav bar ─────────────────────────────────────────────────────────────
  // ✅ Fiel al diseño: home, lista, estadísticas, botón + verde cuadrado

  Widget _buildNavBar() {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Home
          Expanded(
            child: _navItem(
              outlineIcon: Icons.home_outlined,
              filledIcon:  Icons.home,
              index: 0,
            ),
          ),
          // Lista
          Expanded(
            child: _navItem(
              outlineIcon: Icons.list_alt_outlined,
              filledIcon:  Icons.list_alt,
              index: 1,
            ),
          ),
          // Estadísticas
          Expanded(
            child: _navItem(
              outlineIcon: Icons.pie_chart_outline,
              filledIcon:  Icons.pie_chart,
              index: 2,
            ),
          ),
          // ✅ Botón + cuadrado verde — idéntico al diseño
          Padding(
            padding: const EdgeInsets.only(right: 20, top: 11, bottom: 11),
            child: GestureDetector(
              onTap: _goToAddTask,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required IconData outlineIcon,
    required IconData filledIcon,
    required int index,
  }) {
    final active = _navIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _navIndex = index),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Icon(
            active ? filledIcon : outlineIcon,
            key: ValueKey(active),
            color: active ? AppColors.primary : Colors.grey.shade400,
            size: 26,
          ),
        ),
      ),
    );
  }

  Future<void> _goToAddTask() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddTaskScreen()),
    );
    if (result == true) _loadAll();
  }
}

// ─── Painter ─────────────────────────────────────────────────────────────────

class CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color  color;
  final Color  trackColor;
  final double strokeWidth;

  const CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth / 2;

    canvas.drawCircle(center, radius,
        Paint()
          ..color       = trackColor
          ..strokeWidth = strokeWidth
          ..style       = PaintingStyle.stroke);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color       = color
        ..strokeWidth = strokeWidth
        ..style       = PaintingStyle.stroke
        ..strokeCap   = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(CircularProgressPainter old) =>
      old.progress != progress;
}