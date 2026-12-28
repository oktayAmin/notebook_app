import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../models/app_settings.dart';
import '../models/note.dart';
import '../services/note_storage.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/note_card.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({
    super.key,
    required this.storage,
    required this.settings,
    required this.onSettingsChanged,
  });

  final NoteStorage storage;
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Note> _notes = [];
  bool _isLoading = true;
  bool _isGridView = false;
  bool _isSearching = false;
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
        ),
      ),
    );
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
    if (_searchQuery.trim().isEmpty) return _notes;
    final query = _searchQuery.trim().toLowerCase();
    return _notes.where((n) {
      return n.title.toLowerCase().contains(query) ||
          n.content.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotes;
    final pinned = filtered.where((n) => n.isPinned).toList();
    final others = filtered.where((n) => !n.isPinned).toList();

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                cursorColor: Colors.white,
                decoration: const InputDecoration(
                  hintText: AppStrings.searchHint,
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text(AppStrings.appName),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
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
          IconButton(
            icon: Icon(
              _isGridView ? Icons.view_list_outlined : Icons.grid_view_outlined,
            ),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: AppStrings.settingsTooltip,
            onPressed: _openSettings,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : filtered.isEmpty
              ? EmptyNotesView(hasSearch: _searchQuery.trim().isNotEmpty)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppThemePresets.pagePadding,
                    12,
                    AppThemePresets.pagePadding,
                    88,
                  ),
                  children: [
                    if (pinned.isNotEmpty) ...[
                      _SectionHeader(
                        title: AppStrings.pinnedSectionTitle,
                        count: pinned.length,
                      ),
                      const SizedBox(height: 8),
                      _buildNotesContainer(pinned),
                      const SizedBox(height: 16),
                    ],
                    if (others.isNotEmpty) ...[
                      if (pinned.isNotEmpty) ...[
                        _SectionHeader(
                          title: AppStrings.otherNotesSectionTitle,
                          count: others.length,
                        ),
                        const SizedBox(height: 8),
                      ],
                      _buildNotesContainer(others),
                    ],
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        tooltip: AppStrings.newNoteTooltip,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildNotesContainer(List<Note> notes) {
    if (_isGridView) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.95,
        ),
        itemCount: notes.length,
        itemBuilder: (context, index) => NoteCard(
          note: notes[index],
          settings: widget.settings,
          isGrid: true,
          onTap: () => _openEditor(notes[index]),
          onTogglePin: () => _togglePin(notes[index]),
          onDelete: () => _deleteNoteWithUndo(notes[index]),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < notes.length; i++) ...[
          NoteCard(
            note: notes[i],
            settings: widget.settings,
            isGrid: false,
            onTap: () => _openEditor(notes[i]),
            onTogglePin: () => _togglePin(notes[i]),
            onDelete: () => _deleteNoteWithUndo(notes[i]),
          ),
          if (i < notes.length - 1)
            const SizedBox(height: AppThemePresets.cardSpacing),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '($count)',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
