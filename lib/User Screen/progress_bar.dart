import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const kPrimaryGradient = LinearGradient(
  colors: [Color(0xFF6F35A5), Color(0xFFF56D91)],
);
const kDefaultPadding = 20.0;

class ProgressBar extends StatefulWidget {
  final Function onTimeUp;
  // Only testDuration (in minutes) is now required.
  final int testDuration;

  const ProgressBar({
    Key? key,
    required this.onTimeUp,
    required this.testDuration,
  }) : super(key: key);

  @override
  _ProgressBarState createState() => _ProgressBarState();
}

class _ProgressBarState extends State<ProgressBar> {
  double progress = 0.0;
  late int totalTime; // Total time in seconds.
  late int timeRemaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    totalTime = widget.testDuration * 60;
    timeRemaining = totalTime;
    progress = 0.0;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timeRemaining <= 0) {
        setState(() {
          progress = 1.0;
          timeRemaining = 0;
        });
        timer.cancel();
        widget.onTimeUp();
      } else {
        setState(() {
          timeRemaining -= 1;
          progress = (totalTime - timeRemaining) / totalTime;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int sec = seconds % 60;
    return "$minutes:${sec.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 35,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white54,
        border: Border.all(color: const Color(0xFF3F4768), width: 3),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                width: constraints.maxWidth * progress,
                decoration: BoxDecoration(
                  gradient: kPrimaryGradient,
                  borderRadius: BorderRadius.circular(45),
                ),
              );
            },
          ),
          Positioned.fill(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('asset/images/clock.svg',color: Colors.black,),
                  Text(
                    "Time Left: ${_formatTime(timeRemaining)}",
                    style: const TextStyle(color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
