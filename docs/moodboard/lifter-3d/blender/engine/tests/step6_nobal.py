# step6.py with the posture switched off (solve.BALANCE = False): the arm-only baseline, to tell arm faults from posture effects. Args after -- as step6 (--db).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, solve; solve.BALANCE = False
exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'step6.py')).read(), 'step6.py', 'exec'))
