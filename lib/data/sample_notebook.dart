import '../models.dart';

const demoEmail = 'demo@example.com';

Notebook sampleNotebook(DateTime now) {
  DateTime daysFromToday(int offset) =>
      DateTime(now.year, now.month, now.day + offset);

  return Notebook(
    name: 'Demo Student',
    email: demoEmail,
    courses: const [
      Course(
        id: 'mobile',
        name: 'Mobile App Development',
        code: 'CS 421',
        instructor: 'Dr. M. Jabari',
        icon: 0,
        color: 0,
        description: 'Dart, Flutter widgets, navigation and local data.',
      ),
      Course(
        id: 'os',
        name: 'Operating Systems',
        code: 'CS 305',
        instructor: 'Dr. H. Salah',
        icon: 1,
        color: 1,
        description: 'Processes, scheduling, synchronization and memory.',
      ),
      Course(
        id: 'software',
        name: 'Software Engineering',
        code: 'CS 340',
        instructor: 'Dr. Lina Ahmad',
        icon: 2,
        color: 2,
        description:
            'Software requirements, design, implementation and testing.',
      ),
      Course(
        id: 'theory',
        name: 'Theory of Computing',
        code: 'CS 318',
        instructor: 'Dr. Samir Ali',
        icon: 3,
        color: 3,
        description: 'Automata, languages, grammars and computability.',
      ),
    ],
    entries: [
      NotebookEntry(
        id: 'state',
        courseId: 'mobile',
        type: EntryType.lecture,
        title: 'Introduction to StatefulWidget',
        content:
            'A StatefulWidget keeps changing values in a separate State object.\n\n'
            'The counter example\n'
            '1. Create the State object with createState().\n'
            '2. Initialize the counter once in initState().\n'
            '3. Call setState() when the button is pressed.\n\n'
            'Flutter calls build() again to show the updated value.',
        createdAt: now.subtract(const Duration(minutes: 18)),
        isBookmarked: true,
      ),
      NotebookEntry(
        id: 'schedule',
        courseId: 'os',
        type: EntryType.announcement,
        title: 'Next lecture will be online',
        content:
            'We will meet online at the usual lecture time. The instructor will post the meeting link on the course page.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      NotebookEntry(
        id: 'design',
        courseId: 'software',
        type: EntryType.date,
        title: 'Design review',
        content:
            'Bring the updated class diagram and a short explanation of the design decisions.',
        createdAt: now.subtract(const Duration(hours: 7)),
        eventDate: daysFromToday(2),
      ),
      NotebookEntry(
        id: 'dfa',
        courseId: 'theory',
        type: EntryType.lecture,
        title: 'DFA and NFA transitions',
        content:
            'In a DFA, every state has exactly one outgoing transition for each input symbol. An NFA can have several possible next states for the same symbol.',
        createdAt: now.subtract(const Duration(days: 1)),
        isBookmarked: true,
      ),
      NotebookEntry(
        id: 'project',
        courseId: 'mobile',
        type: EntryType.date,
        title: 'Notebook project submission',
        content:
            'Demonstrate creating a course, adding an entry and finding a bookmarked note. Submit the Flutter source code.',
        eventDate: daysFromToday(5),
        createdAt: now.subtract(const Duration(days: 2)),
        isBookmarked: true,
      ),
      NotebookEntry(
        id: 'docs',
        courseId: 'mobile',
        type: EntryType.resource,
        title: 'Flutter navigation guide',
        content:
            'Examples of pushing a route and returning to the previous screen.\n\nhttps://docs.flutter.dev/cookbook/navigation/navigation-basics',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      NotebookEntry(
        id: 'scheduling',
        courseId: 'os',
        type: EntryType.lecture,
        title: 'Round-robin scheduling',
        content:
            'Each process receives a time quantum. An unfinished process returns to the back of the ready queue when its quantum expires.',
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      NotebookEntry(
        id: 'lab',
        courseId: 'os',
        type: EntryType.date,
        title: 'Synchronization workshop',
        content:
            'The lab will cover critical sections and semaphores. Bring the producer-consumer example.',
        createdAt: now.subtract(const Duration(days: 4, hours: 1)),
        eventDate: daysFromToday(9),
      ),
      NotebookEntry(
        id: 'reqs',
        courseId: 'software',
        type: EntryType.general,
        title: 'Questions for the instructor',
        content:
            'Which non-functional requirements can we measure during a short demonstration?',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      NotebookEntry(
        id: 'grammar',
        courseId: 'theory',
        type: EntryType.general,
        title: 'Grammar simplification',
        content:
            'Review the examples for eliminating useless symbols, empty productions and unit productions.',
        createdAt: now.subtract(const Duration(days: 6)),
      ),
    ],
  );
}
