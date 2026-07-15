import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';

class FloatingCalculator extends StatefulWidget {
  final VoidCallback onClose;
  
  const FloatingCalculator({super.key, required this.onClose});

  @override
  State<FloatingCalculator> createState() => _FloatingCalculatorState();
}


class _FloatingCalculatorState extends State<FloatingCalculator> {
  Offset? position;
  String equation = '';
  String result = '0';
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onButtonPressed(String text) {
    setState(() {
      if (text == 'C') {
        equation = '';
        result = '0';
      } else if (text == '⌫') {
        if (equation.isNotEmpty) {
          equation = equation.substring(0, equation.length - 1);
        }
      } else if (text == '=') {
        _calculate();
      } else {
        // Prevent multiple operators
        if (equation.isNotEmpty) {
          final lastChar = equation[equation.length - 1];
          final operators = ['+', '-', '×', '÷', '%', '.'];
          if (operators.contains(text) && operators.contains(lastChar)) {
            return;
          }
        }
        equation += text;
      }
    });
  }

  void _calculate() {
    if (equation.isEmpty) return;
    try {
      String expression = equation;
      expression = expression.replaceAll('×', '*');
      expression = expression.replaceAll('÷', '/');
      
      Parser p = Parser();
      Expression exp = p.parse(expression);
      
      ContextModel cm = ContextModel();
      double eval = exp.evaluate(EvaluationType.REAL, cm);
      
      setState(() {
        if (eval == eval.truncateToDouble()) {
          result = eval.truncate().toString();
        } else {
          result = eval.toStringAsFixed(4);
          if (result.contains('.')) {
            result = result.replaceAll(RegExp(r'0*$'), '').replaceAll(RegExp(r'\.$'), '');
          }
        }
      });
    } catch (e) {
      setState(() {
        result = 'Hata';
      });
    }
  }

  Widget _buildButton(String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOperator = ['+', '-', '×', '÷', '='].contains(text);
    final isAction = ['C', '⌫', '%'].contains(text);
    
    Color bgColor = isDark ? Colors.white12 : Colors.black12;
    Color textColor = isDark ? Colors.white : Colors.black87;
    
    if (isOperator) {
      bgColor = Colors.blueAccent.withValues(alpha: 0.8);
      textColor = Colors.white;
    } else if (isAction) {
      bgColor = Colors.redAccent.withValues(alpha: 0.8);
      textColor = Colors.white;
    }

    return Expanded(
      flex: text == '0' ? 2 : 1,
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _onButtonPressed(text),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              child: Text(
                text,
                style: TextStyle(fontSize: 20, color: textColor, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (position == null) {
      final size = MediaQuery.of(context).size;
      position = Offset(size.width - 300, size.height - 450); // Sağ alt köşe
    }
    
    return Positioned(
      left: position!.dx,
      top: position!.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            position = position! + details.delta;
          });
        },
        child: Focus(
          focusNode: _focusNode,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent) {
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.numpad0 || key == LogicalKeyboardKey.digit0) _onButtonPressed('0');
              else if (key == LogicalKeyboardKey.numpad1 || key == LogicalKeyboardKey.digit1) _onButtonPressed('1');
              else if (key == LogicalKeyboardKey.numpad2 || key == LogicalKeyboardKey.digit2) _onButtonPressed('2');
              else if (key == LogicalKeyboardKey.numpad3 || key == LogicalKeyboardKey.digit3) _onButtonPressed('3');
              else if (key == LogicalKeyboardKey.numpad4 || key == LogicalKeyboardKey.digit4) _onButtonPressed('4');
              else if (key == LogicalKeyboardKey.numpad5 || key == LogicalKeyboardKey.digit5) _onButtonPressed('5');
              else if (key == LogicalKeyboardKey.numpad6 || key == LogicalKeyboardKey.digit6) _onButtonPressed('6');
              else if (key == LogicalKeyboardKey.numpad7 || key == LogicalKeyboardKey.digit7) _onButtonPressed('7');
              else if (key == LogicalKeyboardKey.numpad8 || key == LogicalKeyboardKey.digit8) _onButtonPressed('8');
              else if (key == LogicalKeyboardKey.numpad9 || key == LogicalKeyboardKey.digit9) _onButtonPressed('9');
              else if (key == LogicalKeyboardKey.numpadAdd || key == LogicalKeyboardKey.minus && event.character == '+') _onButtonPressed('+');
              else if (key == LogicalKeyboardKey.numpadSubtract || key == LogicalKeyboardKey.minus) _onButtonPressed('-');
              else if (key == LogicalKeyboardKey.numpadMultiply || key == LogicalKeyboardKey.asterisk) _onButtonPressed('×');
              else if (key == LogicalKeyboardKey.numpadDivide || key == LogicalKeyboardKey.slash) _onButtonPressed('÷');
              else if (key == LogicalKeyboardKey.numpadDecimal || key == LogicalKeyboardKey.period || key == LogicalKeyboardKey.comma) _onButtonPressed('.');
              else if (key == LogicalKeyboardKey.numpadEnter || key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.equal) _onButtonPressed('=');
              else if (key == LogicalKeyboardKey.backspace) _onButtonPressed('⌫');
              else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyC) _onButtonPressed('C');
            }
            return KeyEventResult.ignored;
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              width: 280,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.black.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)
                ]
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.drag_indicator, size: 20, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text('Hesap Makinesi', style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      InkWell(
                        onTap: widget.onClose,
                        child: const Icon(Icons.close, size: 20, color: Colors.grey),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black45 : Colors.white70,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          equation.isEmpty ? '0' : equation,
                          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          result,
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    children: [
                      Row(children: ['C', '⌫', '%', '÷'].map(_buildButton).toList()),
                      Row(children: ['7', '8', '9', '×'].map(_buildButton).toList()),
                      Row(children: ['4', '5', '6', '-'].map(_buildButton).toList()),
                      Row(children: ['1', '2', '3', '+'].map(_buildButton).toList()),
                      Row(children: ['0', '.', '='].map(_buildButton).toList()),
                    ],
                  )
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}
