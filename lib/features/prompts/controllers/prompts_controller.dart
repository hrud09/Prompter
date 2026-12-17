import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/repositories/prompt_repository.dart';
import '../../../models/prompt.dart';

enum LibraryViewMode { list, grid }

class PromptsController extends ChangeNotifier {
  PromptsController(this._repository, {SharedPreferences? preferences})
    : _preferences = preferences {
    final String? sortName = preferences?.getString(_sortKey);
    _sort = PromptSort.values.firstWhere(
      (PromptSort value) => value.name == sortName,
      orElse: () => PromptSort.recent,
    );
    _viewMode = preferences?.getString(_viewKey) == LibraryViewMode.grid.name
        ? LibraryViewMode.grid
        : LibraryViewMode.list;
  }

  static const Duration _searchDebounce = Duration(milliseconds: 180);

  /// How long a deleted prompt can be restored before it's really removed.
  static const Duration undoWindow = Duration(seconds: 5);
  static const String _sortKey = 'library.sort';
  static const String _viewKey = 'library.view';

  final PromptRepository _repository;
  final SharedPreferences? _preferences;

  List<Prompt> _prompts = const <Prompt>[];
  final Map<String, Timer> _pendingDeletes = <String, Timer>{};
  final Map<String, Prompt> _pendingPrompts = <String, Prompt>{};
  String _query = '';
  String? _groupFilter;
  bool _favoritesOnly = false;
  late PromptSort _sort;
  late LibraryViewMode _viewMode;
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  Timer? _debounce;
  int _requestId = 0;

  /// Visible prompts: anything waiting to be deleted is hidden.
  List<Prompt> get prompts => _pendingDeletes.isEmpty
      ? _prompts
      : _prompts
            .where((Prompt p) => !_pendingDeletes.containsKey(p.id))
            .toList(growable: false);
  String get query => _query;
  String? get groupFilter => _groupFilter;
  bool get favoritesOnly => _favoritesOnly;
  PromptSort get sort => _sort;
  LibraryViewMode get viewMode => _viewMode;
  bool get isLoading => _isLoading && !_hasLoadedOnce;
  String? get errorMessage => _errorMessage;
  bool get isSearching => _query.trim().isNotEmpty;
  bool get isFiltered => isSearching || _groupFilter != null || _favoritesOnly;
  bool get hasPrompts => prompts.isNotEmpty;

  Future<void> load() async {
    final int requestId = ++_requestId;
    try {
      final List<Prompt> result = await _repository.fetchAll(
        query: _query,
        groupId: _groupFilter,
        favoritesOnly: _favoritesOnly,
        sort: _sort,
      );
      if (requestId != _requestId) {
        return;
      }
      _prompts = result;
      _errorMessage = null;
    } on PromptRepositoryException catch (error) {
      if (requestId != _requestId) {
        return;
      }
      _errorMessage = error.message;
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        _hasLoadedOnce = true;
        notifyListeners();
      }
    }
  }

  void search(String query) {
    if (query == _query) {
      return;
    }
    _query = query;
    notifyListeners();
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, load);
  }

  void clearSearch() => search('');

  void filterByGroup(String? groupId) {
    if (groupId == _groupFilter) {
      return;
    }
    _groupFilter = groupId;
    notifyListeners();
    load();
  }

  void setFavoritesOnly(bool value) {
    if (value == _favoritesOnly) {
      return;
    }
    _favoritesOnly = value;
    notifyListeners();
    load();
  }

  void clearFilters() {
    _query = '';
    _groupFilter = null;
    _favoritesOnly = false;
    notifyListeners();
    load();
  }

  void setSort(PromptSort sort) {
    if (sort == _sort) {
      return;
    }
    _sort = sort;
    _preferences?.setString(_sortKey, sort.name);
    notifyListeners();
    load();
  }

  void setViewMode(LibraryViewMode mode) {
    if (mode == _viewMode) {
      return;
    }
    _viewMode = mode;
    _preferences?.setString(_viewKey, mode.name);
    notifyListeners();
  }

  Future<Prompt?> findById(String id) => _repository.findById(id);

  Future<List<Prompt>> fetchForGroup(String groupId) =>
      _repository.fetchAll(groupId: groupId, sort: _sort);

  Future<void> save(Prompt prompt) async {
    await _repository.save(prompt);
    await load();
  }

  /// Flips the favorite flag right away, then persists it.
  Future<void> toggleFavorite(Prompt prompt) async {
    final bool value = !prompt.isFavorite;
    _prompts = <Prompt>[
      for (final Prompt p in _prompts)
        p.id == prompt.id ? p.copyWith(isFavorite: value) : p,
    ];
    if (_favoritesOnly && !value) {
      _prompts = _prompts
          .where((Prompt p) => p.id != prompt.id)
          .toList(growable: false);
    }
    notifyListeners();
    try {
      await _repository.setFavorite(prompt.id, isFavorite: value);
    } finally {
      await load();
    }
  }

  /// Hides [prompt] now and deletes it for real after [undoWindow] unless
  /// [undoDelete] is called first.
  void deleteWithUndo(Prompt prompt) {
    _pendingDeletes[prompt.id]?.cancel();
    _pendingPrompts[prompt.id] = prompt;
    _pendingDeletes[prompt.id] = Timer(
      undoWindow,
      () => _commitDelete(prompt.id),
    );
    notifyListeners();
  }

  void undoDelete(String promptId) {
    _pendingDeletes.remove(promptId)?.cancel();
    _pendingPrompts.remove(promptId);
    notifyListeners();
  }

  /// Deletes every prompt still waiting in the undo window right away.
  Future<void> flushPendingDeletes() async {
    for (final String id in _pendingDeletes.keys.toList()) {
      await _commitDelete(id);
    }
  }

  Future<void> _commitDelete(String promptId) async {
    _pendingDeletes.remove(promptId)?.cancel();
    final Prompt? prompt = _pendingPrompts.remove(promptId);
    if (prompt == null) {
      return;
    }
    try {
      await _repository.delete(prompt);
    } on PromptRepositoryException catch (error) {
      _errorMessage = error.message;
    }
    await load();
  }

  Future<void> delete(Prompt prompt) async {
    await _repository.delete(prompt);
    await load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final Timer timer in _pendingDeletes.values) {
      timer.cancel();
    }
    for (final Prompt prompt in _pendingPrompts.values) {
      unawaited(_repository.delete(prompt).catchError((Object _) {}));
    }
    super.dispose();
  }
}
