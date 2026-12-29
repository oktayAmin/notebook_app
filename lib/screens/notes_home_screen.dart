import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../core/utils/jalali_date.dart';
import '../models/ai_config.dart';
import '../models/app_settings.dart';
import '../models/note.dart';
import '../models/note_block.dart';
import '../services/ai_agent_service.dart';
import '../services/ai_chat_storage.dart';
import '../services/app_lock_service.dart';
import '../services/backup_service.dart';
import '../services/note_storage.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/note_card.dart';
import 'ai_agent_screen.dart';
import 'ai_settings_screen.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({
    super.key,
    required this.storage,
    required this.settings,
    required this.onSettingsChanged,
    required this.aiSettingsListenable,
    required this.onAiSettingsChanged,
    this.lockService,
    this.backupService,
    this.aiAgentService,
  });

  final NoteStorage storage;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;
  final ValueListenable<AiSettings> aiSettingsListenable;
  final ValueChanged<AiSettings> onAiSettingsChanged;
  final AppLockService? lockService;
  final BackupService? backupService;
  final AiAgentService? aiAgentService;

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Note> _notes = [];
  bool _isLoading = true;
  bool _isSearching = false;
  bool _onlyPinned = false;
  String _selectedCategory = AppStrings.allCategory;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final loaded = await widget.storage.loadNotes();
    if (!mounted) return;
    setState(() {
      _notes = _sortedNotes(loaded);
      _isLoading = false;
    });
  }

  List<Note> _sortedNotes(List<Note> list) {
    final copy = List<Note>.from(list);
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return copy;
  }

  Future<void> _persistNotes(List<Note> updated) async {
    setState(() {
      _notes = _sortedNotes(updated);
    });
    await widget.storage.saveNotes(_notes);
  }

  Future<void> _openEditor([Note? existing]) async {
    final result = await Navigator.of(context).push<NoteEditorResult>(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          note: existing,
          settings: widget.settings,
        ),
      ),
    );

    if (result == null) return;

    if (result.deleted && existing != null) {
      await _deleteNoteWithUndo(existing);
      return;
    }

    if (result.note != null) {
      final saved = result.note!;
      final updated = List<Note>.from(_notes);
      final index = updated.indexWhere((n) => n.id == saved.id);
      if (index >= 0) {
        updated[index] = saved;
      } else {
        updated.add(saved);
      }
      await _persistNotes(updated);
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          settings: widget.settings,
          onSettingsChanged: widget.onSettingsChanged,
          aiSettingsListenable: widget.aiSettingsListenable,
          onAiSettingsChanged: widget.onAiSettingsChanged,
          notes: _notes,
          lockService: widget.lockService ?? AppLockService(),
          backupService: widget.backupService ?? BackupService(),
          onBackupRestored: (restoredNotes, restoredSettings) async {
            final byId = {for (final n in _notes) n.id: n};
            for (final n in restoredNotes) {
              byId[n.id] = n;
            }
            await _persistNotes(byId.values.toList());
            if (restoredSettings != null) {
              widget.onSettingsChanged(restoredSettings);
            }
          },
        ),
      ),
    );
  }

  void _openAiAgent() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiAgentScreen(
          notes: _notes,
          onNotesUpdated: _persistNotes,
          aiSettingsListenable: widget.aiSettingsListenable,
          agentService: widget.aiAgentService ?? AiAgentService(),
          chatStorage: AiChatStorage(),
          onOpenAiSettings: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AiSettingsScreen(
                  aiSettingsListenable: widget.aiSettingsListenable,
                  onAiSettingsChanged: widget.onAiSettingsChanged,
                ),
              ),
            );
          },
          onSaveResponseAsNote: (text) async {
            final now = DateTime.now();
            final newNote = Note(
              id: now.microsecondsSinceEpoch.toString(),
              title: 'تحلیل ایجنت هوشمند',
              createdAt: now,
              updatedAt: now,
              category: 'ایده‌ها',
              blocks: [
                NoteBlock(
                  id: '${now.microsecondsSinceEpoch}_ai',
                  type: NoteBlockType.paragraph,
                  text: text,
                ),
              ],
            );
            await _persistNotes([newNote, ..._notes]);
          },
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteFromList(Note note) async {
    final confirmed = await AppConfirmDialog.showDeleteConfirmation(context);
    if (confirmed && mounted) {
      await _deleteNoteWithUndo(note);
    }
  }

  Future<void> _deleteNoteWithUndo(Note note) async {
    final updated = _notes.where((n) => n.id != note.id).toList();
    await _persistNotes(updated);

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(AppStrings.noteDeletedMessage),
        action: SnackBarAction(
          label: AppStrings.undoAction,
          onPressed: () {
            final restored = List<Note>.from(_notes)..add(note);
            _persistNotes(restored);
          },
        ),
      ),
    );
  }

  Future<void> _togglePin(Note note) async {
    final updated = _notes.map((n) {
      if (n.id == note.id) {
        return n.copyWith(isPinned: !n.isPinned);
      }
      return n;
    }).toList();
    await _persistNotes(updated);
  }

  List<Note> get _filteredNotes {
    return _notes.where((n) {
      if (_onlyPinned && !n.isPinned) return false;
      if (_selectedCategory != AppStrings.allCategory &&
          n.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final query = _searchQuery.trim().toLowerCase();
        return n.title.toLowerCase().contains(query) ||
            n.previewText.toLowerCase().contains(query);
      }
      return true;
    }).toList();
  }

  int _countForCategory(String category) {
    if (category == AppStrings.allCategory) return _notes.length;
    return _notes.where((n) => n.category == category).length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listBgColor = AppThemePresets.listBgById(
      widget.settings.listBgId,
    ).resolve(theme.brightness);
    final filtered = _filteredNotes;
    final categories = [
      AppStrings.allCategory,
      ...AppThemePresets.noteCategories,
    ];

    return Scaffold(
      backgroundColor: listBgColor,
      appBar: AppBar(
        backgroundColor: listBgColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: AppStrings.searchHint,
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.welcomeHeader,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Text(AppStrings.appName),
                ],
              ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.amber.shade600,
              child: IconButton(
                icon: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                tooltip: AppStrings.navAiAgent,
                onPressed: _openAiAgent,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _onlyPinned ? Icons.filter_list_off : Icons.filter_list_rounded,
            ),
            tooltip: AppStrings.navPinned,
            onPressed: () => setState(() => _onlyPinned = !_onlyPinned),
          ),
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search_rounded),
            tooltip: _isSearching
                ? AppStrings.closeSearchTooltip
                : AppStrings.searchTooltip,
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = _selectedCategory == cat;
                final count = JalaliDateFormatter.toPersianDigits(
                  _countForCategory(cat).toString(),
                );
                return ChoiceChip(
                  label: Text('$cat ($count)'),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: theme.colorScheme.onSurface,
                  backgroundColor: theme.colorScheme.surface,
                  side: BorderSide(
                    color: isSelected
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.6),
                  ),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: isSelected
                        ? theme.colorScheme.surface
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? EmptyNotesView(
                        hasSearch: _searchQuery.trim().isNotEmpty ||
                            _onlyPinned ||
                            _selectedCategory != AppStrings.allCategory,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppThemePresets.pagePadding,
                          4,
                          AppThemePresets.pagePadding,
                          96,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppThemePresets.cardSpacing),
                        itemBuilder: (context, index) {
                          final note = filtered[index];
                          return NoteCard(
                            note: note,
                            settings: widget.settings,
                            onTap: () => _openEditor(note),
                            onTogglePin: () => _togglePin(note),
                            onDelete: () => _confirmAndDeleteFromList(note),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: AppStrings.newNoteTooltip,
        elevation: 4,
        child: const Icon(Icons.add, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _BottomNavItem(
              icon: Icons.home_rounded,
              label: AppStrings.navNotes,
              selected: !_onlyPinned,
              onTap: () => setState(() => _onlyPinned = false),
            ),
            _BottomNavItem(
              icon: Icons.push_pin_rounded,
              label: AppStrings.navPinned,
              selected: _onlyPinned,
              onTap: () => setState(() => _onlyPinned = true),
            ),
            const SizedBox(width: 48),
            _BottomNavItem(
              icon: Icons.auto_awesome_rounded,
              label: AppStrings.navAiAgent,
              selected: false,
              onTap: _openAiAgent,
            ),
            _BottomNavItem(
              icon: Icons.settings_rounded,
              label: AppStrings.navSettings,
              selected: false,
              onTap: _openSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
