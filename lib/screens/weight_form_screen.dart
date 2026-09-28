import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/weight/weight_bloc.dart';
import '../blocs/weight/weight_event.dart';
import '../blocs/weight/weight_state.dart';

/// A hardcoded dogfooding screen specifically for logging a Weight entry.
class WeightFormScreen extends StatefulWidget {
  const WeightFormScreen({super.key});

  @override
  State<WeightFormScreen> createState() => _WeightFormScreenState();
}

class _WeightFormScreenState extends State<WeightFormScreen> {
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Opens a calendar picker so the user can easily backdate their logs.
  void _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  /// Validates the input and fires the SaveWeightRequested event to the BLoC.
  void _saveWeight() {
    final weightValue = double.tryParse(_weightController.text);
    if (weightValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid weight.')),
      );
      return;
    }

    context.read<WeightBloc>().add(
      SaveWeightRequested(
        weight: weightValue,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        logTime: _selectedDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Weight'),
      ),
      body: BlocConsumer<WeightBloc, WeightState>(
        listener: (context, state) {
          if (state is WeightSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Weight saved successfully!')),
            );
            // Reset the form after a successful save
            _weightController.clear();
            _notesController.clear();
            setState(() {
              _selectedDate = DateTime.now();
            });
          } else if (state is WeightFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error: ${state.error}')),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is WeightSaving;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Weight (kg/lbs)',
                    border: OutlineInputBorder(),
                  ),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Date: ', style: TextStyle(fontSize: 16)),
                    Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: isLoading ? null : _pickDate,
                      child: const Text('Change Date'),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: isLoading ? null : _saveWeight,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Save Log', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
