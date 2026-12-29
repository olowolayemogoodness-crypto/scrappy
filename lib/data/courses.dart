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
  Course('CSC 203', 'Discrete Structures', Color(0xFF7C3AED), Icons.hub_outlined, [
    'discrete', 'set theory', 'subset', 'relation', 'equivalence relation', 'proposition', 'predicate',
    'quantifier', 'tautology', 'proof', 'induction', 'pigeonhole', 'permutation', 'combination', 'counting',
    'recurrence', 'graph', 'vertex', 'vertices', 'tree', 'bijective', 'injective', 'surjective',
  ]),
  Course('ENT 211', 'Entrepreneurship and Innovation', Color(0xFFD97706), Icons.lightbulb_outline, [
    'entrepreneur', 'entrepreneurship', 'innovation', 'business plan', 'startup', 'start-up', 'venture', 'sme',
    'small business', 'opportunity', 'feasibility', 'creativity', 'market', 'customer', 'profit', 'capital', 'investor',
  ]),
  Course('SEN 201', 'Introduction to Software Engineering', Color(0xFF2563EB), Icons.account_tree_outlined, [
    'software engineering', 'software process', 'sdlc', 'life cycle', 'waterfall', 'agile', 'scrum', 'requirement',
    'uml', 'use case', 'software design', 'architecture', 'maintenance', 'software testing', 'stakeholder',
    'prototype', 'software crisis', 'spiral model',
  ]),
  Course('COS 201', 'Computer Programming', Color(0xFF059669), Icons.code, [
    'programming', 'program', 'variable', 'data type', 'loop', 'for loop', 'while loop', 'function', 'array',
    'string', 'recursion', 'object-oriented', 'class', 'object', 'python', 'java', 'c++', 'compiler', 'syntax',
    'algorithm', 'flowchart', 'pseudocode', 'debug',
  ]),
  Course('MTH 201', 'Mathematical Methods', Color(0xFFDC2626), Icons.functions, [
    'differential equation', 'ode', 'partial derivative', 'partial differentiation', 'jacobian', 'lagrange',
    'multiple integral', 'double integral', 'gradient', 'divergence', 'curl', 'vector field', 'laplace', 'fourier',
    'series', 'taylor', 'maclaurin', 'integrating factor', 'homogeneous',
  ]),
  Course('IFT 211', 'Digital Logic Design', Color(0xFF0891B2), Icons.memory, [
    'logic gate', 'and gate', 'or gate', 'nand', 'nor', 'xor', 'karnaugh', 'k-map', 'flip-flop', 'flip flop',
    'latch', 'multiplexer', 'decoder', 'encoder', 'half adder', 'full adder', 'combinational', 'sequential circuit',
    'counter', 'register', 'binary', 'octal', 'hexadecimal', 'truth table', 'boolean',
  ]),
  Course('FSEN203', 'Mathematical Modelling for Software Engineering', Color(0xFFDB2777), Icons.schema_outlined, [
    'mathematical model', 'modelling', 'modeling', 'simulation', 'formal method', 'formal specification',
    'z notation', 'vdm', 'state machine', 'finite state', 'petri net', 'markov', 'queue', 'queueing',
    'optimization', 'optimisation', 'linear programming', 'model validation',
  ]),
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
