import 'package:flutter/material.dart';
import '../Model/question_model.dart';
import 'options_screen.dart';

class QuestionCard extends StatefulWidget {
  final Question question;
  final Function(Question, int) onOptionSelected;

  const QuestionCard({
    super.key,
    required this.question,
    required this.onOptionSelected,
  });

  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  int? selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      // mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 08),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.question.question,textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              ...List.generate(widget.question.options.length, (index) {
                bool isSelected = selectedIndex == index;
                // If the option is selected, determine if it's correct.
                bool? isCorrect;
                if (isSelected) {
                  isCorrect = widget.question.answer == index;
                }
                return Options(
                  text: widget.question.options[index],
                  index: index,
                  press: () {
                    // Only allow a selection if nothing is selected yet.
                    if (selectedIndex == null) {
                      setState(() {
                        selectedIndex = index;
                      });
                      widget.onOptionSelected(widget.question, index);
                    }
                  },
                  questionId: '',
                  isSelected: isSelected,
                  isCorrect: isCorrect,
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
