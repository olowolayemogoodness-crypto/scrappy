import 'package:flutter/material.dart';

class Course {
  const Course(this.code, this.title, this.color, this.icon, this.keywords);
  final String code;
  final String title;
  final Color color;
  final IconData icon;
  final List<String> keywords;
}


const courses = [
  Course('CSC 203', 'Discrete Structures',Color(0xFF7C3AED), Icons.hub_outlined,['discrete', 'set theory','subset','relation', 'equivalence relation', 'proposition', 'predicate','quantifier', 'tautology', 'proof', 'induction', 'pigeonhole', 'permutation', 'combination', 'injective', 'surjective', 'counting','vertices', 'tree','vertex','graph','recurrence']),
  Course('ENT 211', 'Entrepreneurship and Innovation', Color(0xFFD97706), Icons.lightbulb_outline, ['entrepreneur', 'entrepreneurship', 'innovation', 'business plan', 'startup', 'start-up', 'venture', 'sme', 'SME', 'investor', 'capital', 'profit', 'market', 'customer', 'creativity','feasibility','opportunity', 'small business']),
  Course('SEN 201', 'Intrduction to Software Engineering', Color(0xFF2563EB), Icons.account_tree_outlined, ['software engneering', 'software process', 'sdlc', 'life cycle', 'uml', 'use case', 'prototype', 'software crises', 'spiral model', 'maintenance', 'architecture', 'software testing', 'stakeholder']),
  Course('COS 201', 'Computer Programming', Color(0xFF059669), Icons.code, ['programming', 'program', 'variable', 'loop', 'for loop', 'data type', 'while loop', 'string', 'recursion', 'object-oriented', 'class', 'object', 'python', 'algorithm', 'pseudocode', 'debug','flowchart', 'java', 'c++', 'compiler',]),
  Course('MTH 201', 'Mathematical Methods', Color(0xFFDC2626), Icons.functions, ['differenetial equation', 'ode', 'derivative', 'partial derivative', 'partial differentiation', 'integeral', 'divergence', 'curl', 'series', 'taylor','homogeneous','gradient',]),
  Course('IFT 211', 'Digital Logic Design', Color(0xFF0891B2), Icons.memory,['logic gate', 'and gate','or gate', 'nand', 'nor', 'xor', 'kk-map', 'latch', 'register', 'binary', 'octal', 'hexadecimal', 'truth table', 'boolean',]),
  Course('FSEN 203', 'Mathematical Modelling for Software Engineering', Color(0xFFDB2777), Icons.schema_outlined, ['mathematics model', 'vdm', 'optimization', 'linear programming', 'model validation', 'finite state', 'markov', 'queue', 'queueing','formal method', 'formal specification', 'simulation', 'modelling']),
];

Course? courseByCode(String code) {
  for (final c in courses) {
    if (c.code == code) return c;
  }
  return null;
}

String courseLabel(String code) => code.isEmpty ? 'Unsorted' : code;

Color courseColor(String code) => courseByCode(code)?.color ?? unsortedColor;

const unsortedColor = Color(0xFF78716C);

