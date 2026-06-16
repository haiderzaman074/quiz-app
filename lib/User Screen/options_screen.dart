import 'package:flutter/material.dart';
import '../Component/custom_color.dart';

class Options extends StatelessWidget {
  final String text;
  final int index;
  final VoidCallback press;
  final String questionId;
  // These parameters remain in case you want to use them elsewhere,
  // but they are not used for styling in this version.
  final bool? isSelected;
  final bool? isCorrect;

  const Options({
    super.key,
    required this.text,
    required this.index,
    required this.press,
    required this.questionId,
    this.isSelected,
    this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: press,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: kDefaultPadding),
        padding: const EdgeInsets.all(kDefaultPadding),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kGrayColor),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          "${index + 1}. $text",
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
