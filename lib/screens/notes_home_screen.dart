import 'package:flutter/material.dart';

import '../models/note.dart';
import '../services/note_storage.dart';
import 'note_editor_screen.dart';

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({
    super.key,
    required this.storage,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final NoteStorage storage;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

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
        builder: (_) => NoteEditorScreen(note: existing),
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

  Future<void> _deleteNoteWithUndo(Note note) async {
    final updated = _notes.where((n) => n.id != note.id).toList();
    await _persistNotes(updated);

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('یادداشت حذف شد'),
        action: SnackBarAction(
          label: 'بازگردانی',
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    if (isToday) {
      return 'امروز $hour:$minute';
    }
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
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
                decoration: const InputDecoration(
                  hintText: 'جستجو در یادداشت‌ها...',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text('دفترچه یادداشت'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? 'بستن جستجو' : 'جستجو',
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
            tooltip: _isGridView ? 'نمایش لیستی' : 'نمایش شبکه‌ای',
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            tooltip: widget.isDarkMode ? 'تم روشن' : 'تم تیره',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : filtered.isEmpty
              ? _EmptyState(hasSearch: _searchQuery.trim().isNotEmpty)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  children: [
                    if (pinned.isNotEmpty) ...[
                      _SectionHeader(title: 'سنجاق‌شده‌ها', count: pinned.length),
                      const SizedBox(height: 8),
                      _buildNotesContainer(pinned),
                      const SizedBox(height: 16),
                    ],
                    if (others.isNotEmpty) ...[
                      if (pinned.isNotEmpty) ...[
                        _SectionHeader(
                          title: 'سایر یادداشت‌ها',
                          count: others.length,
                        ),
                        const SizedBox(height: 8),
                      ],
                      _buildNotesContainer(others),
                    ],
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('یادداشت جدید'),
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
        itemBuilder: (context, index) => _NoteCard(
          note: notes[index],
          dateLabel: _formatDate(notes[index].updatedAt),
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
          _NoteCard(
            note: notes[i],
            dateLabel: _formatDate(notes[i].updatedAt),
            isGrid: false,
            onTap: () => _openEditor(notes[i]),
            onTogglePin: () => _togglePin(notes[i]),
            onDelete: () => _deleteNoteWithUndo(notes[i]),
          ),
          if (i < notes.length - 1) const SizedBox(height: 10),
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

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.dateLabel,
    required this.isGrid,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
  });

  final Note note;
  final String dateLabel;
  final bool isGrid;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = note.cardColor(theme.brightness);

    return Card(
      color: cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: isGrid ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.title.isEmpty ? 'بدون عنوان' : note.title,
                      maxLines: isGrid ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: note.title.isEmpty
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onSelected: (value) {
                      if (value == 'pin') {
                        onTogglePin();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'pin',
                        child: Row(
                          children: [
                            Icon(
                              note.isPinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(note.isPinned ? 'برداشتن سنجاق' : 'سنجاق کردن'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 18),
                            SizedBox(width: 8),
                            Text('حذف'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                if (isGrid)
                  Expanded(
                    child: Text(
                      note.content,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Text(
                    note.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ] else if (isGrid)
                const Spacer(),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (note.isPinned) ...[
                    Icon(
                      Icons.push_pin,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    dateLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasSearch});

  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasSearch ? Icons.search_off_rounded : Icons.note_alt_outlined,
              size: 72,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              hasSearch ? 'یادداشتی پیدا نشد' : 'هنوز یادداشتی ندارید',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'عبارت دیگری را جستجو کنید.'
                  : 'برای نوشتن اولین یادداشت، دکمه «یادداشت جدید» را بزنید.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
