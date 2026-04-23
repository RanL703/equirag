import 'package:flutter/material.dart';

class ProgressStepper extends StatelessWidget {
  const ProgressStepper({
    super.key,
    required this.activeIndex,
    required this.labels,
  });

  final int activeIndex;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(labels.length, (index) {
        final isDone = index < activeIndex;
        final isActive = index == activeIndex;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDone || isActive
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  isDone ? '✓' : '${index + 1}',
                  style: TextStyle(
                    color: isDone || isActive ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  labels[index],
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
