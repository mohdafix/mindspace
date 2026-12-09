import 'package:flutter/material.dart';
import 'package:mindspace/core/assistant/workspace.dart';

class InteractiveCalculatorWidget extends StatefulWidget {
  final InteractiveCalculatorComponent component;

  const InteractiveCalculatorWidget({super.key, required this.component});

  @override
  State<InteractiveCalculatorWidget> createState() => _InteractiveCalculatorWidgetState();
}

class _InteractiveCalculatorWidgetState extends State<InteractiveCalculatorWidget> {
  late double loanPrincipal;
  late double annualInterestRate;
  late int loanTermYears;
  
  @override
  void initState() {
    super.initState();
    loanPrincipal = (widget.component.initialParams['principal'] as num?)?.toDouble() ?? 100000;
    annualInterestRate = (widget.component.initialParams['rate'] as num?)?.toDouble() ?? 5.0;
    loanTermYears = (widget.component.initialParams['term'] as num?)?.toInt() ?? 5;
  }

  void _calculate() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Simple mock calculation for demonstration
    final monthlyRate = (annualInterestRate / 100) / 12;
    final numPayments = loanTermYears * 12;
    final double monthlyPayment;
    if (monthlyRate > 0) {
      monthlyPayment = (loanPrincipal * monthlyRate) / (1 - (1 / (1 + monthlyRate))); // Approximate
    } else {
      monthlyPayment = loanPrincipal / numPayments;
    }
    
    final totalOverall = monthlyPayment * numPayments;
    final totalInterest = totalOverall - loanPrincipal;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.component.title,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          
          // Result Header
          Center(
            child: Column(
              children: [
                Text(
                  'ESTIMATED MONTHLY PAYMENT',
                  style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1),
                ),
                Text(
                  '\$${monthlyPayment.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          
          // Sliders
          _buildSlider(
            context, 
            'Loan Principal', 
            '\$${loanPrincipal.toStringAsFixed(0)}', 
            loanPrincipal, 
            10000, 
            500000, 
            (val) { loanPrincipal = val; _calculate(); }
          ),
          const SizedBox(height: 16),
          _buildSlider(
            context, 
            'Annual Interest Rate', 
            '${annualInterestRate.toStringAsFixed(2)}%', 
            annualInterestRate, 
            1, 
            15, 
            (val) { annualInterestRate = val; _calculate(); }
          ),
          const SizedBox(height: 16),
          _buildSlider(
            context, 
            'Loan Term', 
            '$loanTermYears Years', 
            loanTermYears.toDouble(), 
            1, 
            35, 
            (val) { loanTermYears = val.toInt(); _calculate(); }
          ),
          
          const SizedBox(height: 24),
          // Summary Footer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryStat(context, 'Total Principal', '\$${loanPrincipal.toStringAsFixed(0)}'),
              _buildSummaryStat(context, 'Total Interest', '\$${totalInterest.toStringAsFixed(0)}', color: Colors.orange),
              _buildSummaryStat(context, 'Overall Cost', '\$${totalOverall.toStringAsFixed(0)}', color: Colors.blue),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSlider(BuildContext context, String label, String valueStr, double value, double min, double max, ValueChanged<double> onChanged) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: theme.textTheme.bodyMedium),
            Text(valueStr, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSummaryStat(BuildContext context, String label, String value, {Color? color}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        Text(value, style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: color ?? theme.colorScheme.onSurface,
        )),
      ],
    );
  }
}
