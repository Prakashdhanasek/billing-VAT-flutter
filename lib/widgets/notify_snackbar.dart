import 'package:accounting_flutter/utils/app_text_styles.dart';

import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';


enum SnackBarType{
  Success,
  Fail
}

class NotifySnackBar {
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
  GlobalKey<ScaffoldMessengerState>();

  static void show(String message, [SnackBarType? type = SnackBarType.Fail]) {
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        backgroundColor:type == SnackBarType.Success? AppColors.primaryBlueColor : AppColors.redColor,
        content: AnimatedSnackBarText(message: message,type: type,),
        duration: Duration(seconds: 2),
      ),
    );
  }
}


class AnimatedSnackBarText extends StatefulWidget {
  final String message;
  final SnackBarType? type;

  const AnimatedSnackBarText({super.key, required this.message, this.type});

  @override
  _AnimatedSnackBarTextState createState() => _AnimatedSnackBarTextState();
}

class _AnimatedSnackBarTextState extends State<AnimatedSnackBarText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _iconFadeAnimation;
  late Animation<double> _textFadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.0),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    _iconFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 0.5, curve: Curves.easeIn),
    );

    _textFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 0.9, curve: Curves.easeIn),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    return SlideTransition(
      position: _slideAnimation,
      child: SizedBox(
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: width * 0.001,
          children: [
            if (widget.type == SnackBarType.Fail)
              FadeTransition(
                opacity: _iconFadeAnimation,
                child:   Icon(
                  Icons.error_outline,
                  color: AppColors.whiteColor,
                  size: 20,
                ),
              ),
            if (widget.type == SnackBarType.Fail) const SizedBox(width: 5),
            Expanded(
              child: FadeTransition(
                opacity: _textFadeAnimation,
                child: Text(
                  widget.message,
                  style: appTextStyle(14, FontWeight.w500, AppColors.whiteColor),
                  maxLines: null,
                  overflow: TextOverflow.visible,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
