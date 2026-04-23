import 'package:flutter/material.dart';

/// Widget for adjusting remediation strategies with interactive sliders
class RemediationSlider extends StatefulWidget {
  final String remediationType;
  final double initialValue;
  final ValueChanged<double> onChanged;

  const RemediationSlider({
    Key? key,
    required this.remediationType,
    required this.initialValue,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<RemediationSlider> createState() => _RemediationSliderState();
}

class _RemediationSliderState extends State<RemediationSlider> {
  late double _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.remediationType),
          Slider(
            value: _value,
            min: 0.0,
            max: 1.0,
            onChanged: (newValue) {
              setState(() {
                _value = newValue;
              });
              widget.onChanged(newValue);
            },
          ),
          Text('Value: ${_value.toStringAsFixed(2)}'),
        ],
      ),
    );
  }
}
