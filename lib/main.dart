import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NeonMazeApp());
}

class NeonMazeApp extends StatelessWidget {
  const NeonMazeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Neon Maze Runner',
      theme: ThemeData.dark(useMaterial3: true),
      home: const MazeRunnerScreen(),
    );
  }
}

class _MazeCell {
  bool top = true;
  bool right = true;
  bool bottom = true;
  bool left = true;
  bool visited = false;
}

class MazeRunnerScreen extends StatefulWidget {
  const MazeRunnerScreen({super.key});

  @override
  State<MazeRunnerScreen> createState() => _MazeRunnerScreenState();
}

class _MazeRunnerScreenState extends State<MazeRunnerScreen> {
  int _level = 1;
  int _score = 0;
  int _secondsLeft = 35;
  bool _isGameOver = false;

  late int _gridSize;
  late List<List<_MazeCell>> _maze;
  Point<int> _player = const Point(0, 0);
  late Point<int> _exit;
  final Set<Point<int>> _gems = {};
  final List<Point<int>> _trail = [];

  Timer? _timer;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _startNewRun();
  }

  void _startNewRun() {
    _level = 1;
    _score = 0;
    _isGameOver = false;
    _generateLevel();
  }

  void _generateLevel() {
    _timer?.cancel();
    _gridSize = min(17, 7 + (_level * 2));
    _maze = List.generate(
      _gridSize,
      (_) => List.generate(_gridSize, (_) => _MazeCell()),
    );

    // Recursive backtracker maze generation
    final stack = <Point<int>>[];
    const start = Point(0, 0);
    _maze[0][0].visited = true;
    stack.add(start);

    while (stack.isNotEmpty) {
      final curr = stack.last;
      final neighbors =
          <(Point<int>, int)>[]; // point, direction (0=T,1=R,2=B,3=L)

      if (curr.y > 0 && !_maze[curr.y - 1][curr.x].visited) {
        neighbors.add((Point(curr.x, curr.y - 1), 0));
      }
      if (curr.x < _gridSize - 1 && !_maze[curr.y][curr.x + 1].visited) {
        neighbors.add((Point(curr.x + 1, curr.y), 1));
      }
      if (curr.y < _gridSize - 1 && !_maze[curr.y + 1][curr.x].visited) {
        neighbors.add((Point(curr.x, curr.y + 1), 2));
      }
      if (curr.x > 0 && !_maze[curr.y][curr.x - 1].visited) {
        neighbors.add((Point(curr.x - 1, curr.y), 3));
      }

      if (neighbors.isNotEmpty) {
        final chosen = neighbors[_rng.nextInt(neighbors.length)];
        final next = chosen.$1;
        final dir = chosen.$2;

        if (dir == 0) {
          _maze[curr.y][curr.x].top = false;
          _maze[next.y][next.x].bottom = false;
        } else if (dir == 1) {
          _maze[curr.y][curr.x].right = false;
          _maze[next.y][next.x].left = false;
        } else if (dir == 2) {
          _maze[curr.y][curr.x].bottom = false;
          _maze[next.y][next.x].top = false;
        } else {
          _maze[curr.y][curr.x].left = false;
          _maze[next.y][next.x].right = false;
        }

        _maze[next.y][next.x].visited = true;
        stack.add(next);
      } else {
        stack.removeLast();
      }
    }

    _player = const Point(0, 0);
    _exit = Point(_gridSize - 1, _gridSize - 1);
    _trail
      ..clear()
      ..add(_player);

    // Place bonus energy gems
    _gems.clear();
    final targetGems = min(8, 3 + _level);
    while (_gems.length < targetGems) {
      final pt = Point(_rng.nextInt(_gridSize), _rng.nextInt(_gridSize));
      if (pt != _player && pt != _exit) {
        _gems.add(pt);
      }
    }

    _secondsLeft = 22 + (_level * 6);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isGameOver) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _secondsLeft = 0;
          _isGameOver = true;
        });
      }
    });

    setState(() {});
  }

  void _tryMove(int dx, int dy) {
    if (_isGameOver) return;
    final cell = _maze[_player.y][_player.x];

    if (dy == -1 && cell.top) return;
    if (dx == 1 && cell.right) return;
    if (dy == 1 && cell.bottom) return;
    if (dx == -1 && cell.left) return;

    final next = Point(_player.x + dx, _player.y + dy);
    if (next.x < 0 ||
        next.x >= _gridSize ||
        next.y < 0 ||
        next.y >= _gridSize) {
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _player = next;
      if (_trail.isEmpty || _trail.last != next) {
        _trail.add(next);
        if (_trail.length > 24) _trail.removeAt(0);
      }

      if (_gems.remove(next)) {
        HapticFeedback.lightImpact();
        _score += 50;
      }

      if (_player == _exit) {
        HapticFeedback.mediumImpact();
        _score += 100 + (_secondsLeft * 5);
        _level++;
        _generateLevel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Neon Maze Runner',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _startNewRun, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _statBadge('LVL $_level', const Color(0xFFA855F7)),
                _statBadge(
                  'TIME: ${_secondsLeft}s',
                  _secondsLeft <= 7
                      ? const Color(0xFFF43F5E)
                      : const Color(0xFFFACC15),
                ),
                _statBadge('SCORE: $_score', const Color(0xFF38BDF8)),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: GestureDetector(
                    onHorizontalDragEnd: (d) {
                      final vx = d.primaryVelocity ?? 0;
                      if (vx.abs() < 90) return;
                      _tryMove(vx < 0 ? -1 : 1, 0);
                    },
                    onVerticalDragEnd: (d) {
                      final vy = d.primaryVelocity ?? 0;
                      if (vy.abs() < 90) return;
                      _tryMove(0, vy < 0 ? -1 : 1);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D1322),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white12, width: 2),
                      ),
                      child: Stack(
                        children: [
                          CustomPaint(
                            painter: _MazePainter(
                              gridSize: _gridSize,
                              maze: _maze,
                              player: _player,
                              exit: _exit,
                              gems: _gems,
                              trail: _trail,
                            ),
                            size: Size.infinite,
                          ),
                          if (_isGameOver)
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.80),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      "TIME'S UP!",
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFFF43F5E),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Final Score: $_score (Level $_level)',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    FilledButton(
                                      onPressed: _startNewRun,
                                      child: const Text('RUN AGAIN'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _dirBtn(Icons.arrow_back, () => _tryMove(-1, 0)),
                const SizedBox(width: 10),
                _dirBtn(Icons.arrow_upward, () => _tryMove(0, -1)),
                const SizedBox(width: 10),
                _dirBtn(Icons.arrow_downward, () => _tryMove(0, 1)),
                const SizedBox(width: 10),
                _dirBtn(Icons.arrow_forward, () => _tryMove(1, 0)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dirBtn(IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 56,
      height: 48,
      child: FilledButton.tonal(
        onPressed: _isGameOver ? null : onTap,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Icon(icon),
      ),
    );
  }

  Widget _statBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }
}

class _MazePainter extends CustomPainter {
  final int gridSize;
  final List<List<_MazeCell>> maze;
  final Point<int> player;
  final Point<int> exit;
  final Set<Point<int>> gems;
  final List<Point<int>> trail;

  _MazePainter({
    required this.gridSize,
    required this.maze,
    required this.player,
    required this.exit,
    required this.gems,
    required this.trail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / gridSize;
    final ch = size.height / gridSize;

    // Draw player trail
    for (int i = 0; i < trail.length; i++) {
      final t = (i + 1) / trail.length;
      final pt = trail[i];
      canvas.drawCircle(
        Offset((pt.x + 0.5) * cw, (pt.y + 0.5) * ch),
        min(cw, ch) * 0.16,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.28 * t),
      );
    }

    // Draw gems
    final gemPaint = Paint()..color = const Color(0xFFFACC15);
    for (final g in gems) {
      final cx = (g.x + 0.5) * cw;
      final cy = (g.y + 0.5) * ch;
      final r = min(cw, ch) * 0.22;
      final diamond = Path()
        ..moveTo(cx, cy - r)
        ..lineTo(cx + r, cy)
        ..lineTo(cx, cy + r)
        ..lineTo(cx - r, cy)
        ..close();
      canvas.drawPath(diamond, gemPaint);
    }

    // Draw exit portal
    final exitCenter = Offset((exit.x + 0.5) * cw, (exit.y + 0.5) * ch);
    canvas.drawCircle(
      exitCenter,
      min(cw, ch) * 0.36,
      Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.30),
    );
    canvas.drawCircle(
      exitCenter,
      min(cw, ch) * 0.24,
      Paint()..color = const Color(0xFF10B981),
    );

    // Draw maze walls
    final wallPaint = Paint()
      ..color = const Color(0xFF6366F1)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (int r = 0; r < gridSize; r++) {
      for (int c = 0; c < gridSize; c++) {
        final cell = maze[r][c];
        final x1 = c * cw;
        final y1 = r * ch;
        final x2 = (c + 1) * cw;
        final y2 = (r + 1) * ch;

        if (cell.top)
          canvas.drawLine(Offset(x1, y1), Offset(x2, y1), wallPaint);
        if (cell.right)
          canvas.drawLine(Offset(x2, y1), Offset(x2, y2), wallPaint);
        if (cell.bottom)
          canvas.drawLine(Offset(x1, y2), Offset(x2, y2), wallPaint);
        if (cell.left)
          canvas.drawLine(Offset(x1, y1), Offset(x1, y2), wallPaint);
      }
    }

    // Draw player orb
    final pCenter = Offset((player.x + 0.5) * cw, (player.y + 0.5) * ch);
    canvas.drawCircle(
      pCenter,
      min(cw, ch) * 0.34,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      pCenter,
      min(cw, ch) * 0.25,
      Paint()..color = const Color(0xFF38BDF8),
    );
  }

  @override
  bool shouldRepaint(covariant _MazePainter oldDelegate) => true;
}
