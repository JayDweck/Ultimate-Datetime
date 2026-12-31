"""Count the differences from an independent source, and show the first few of each kind"""
import collections
import sys

sys.stdout.reconfigure(encoding="utf-8")
counts, differences, examples = collections.Counter(), collections.Counter(), collections.defaultdict(list)


def differs(kind, *details):
    differences[kind] += 1
    if len(examples[kind]) < 5:
        examples[kind].append(details)


def finish(name, expected=()):
    """Print the results, and stop with an error if there is a difference that is not of an expected kind"""
    print("== %s: %s" % (name, ", ".join("%s %d" % item for item in counts.items())))
    for kind, count in differences.items():
        print("   %s: %d%s" % (kind, count, " (expected)" if kind in expected else " DIFFERENT"))
        if kind not in expected:
            for details in examples[kind]:
                print("      ", *(str(d).strip() for d in details))
    if not counts:
        sys.exit("Nothing was compared")
    if any(kind not in expected for kind in differences):
        sys.exit(1)
    print("   No unexpected differences")
