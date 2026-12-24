import 'package:flutter/widgets.dart';

/// Where a value sits in its row: the end edge of the page's own direction, not
/// the string's.
///
/// A Latin number inside an Arabic row would otherwise start from its own left
/// and the rows of a card would not share an edge. The string still lays out in
/// its own direction inside that box, so a number and its currency stay LTR.
///
/// It was a private method on the profile screen; the same edge is wanted
/// anywhere a label sits opposite a value.
TextAlign endAlignedText(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? TextAlign.left
        : TextAlign.right;
