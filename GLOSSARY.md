# PUMPLEX

A workout game: the player's own pixel character lives in a small world and does the player's sport with them.

## Language

**Player**:
The person who uses the app, whatever their **Sport**.
_Avoid_: User, lifter (except for the lifting **Sport**), athlete

**Buddy**:
The **Player**'s own created character, shown in the world, who does the workout's **Sport** with them and talks through the **Coach bubble**.
_Avoid_: Avatar, mascot, lifter sprite, lifting buddy, companion

**Sport**:
One kind of training the app knows: lifting, running, walking, cycling, home cardio or **Climbing**.
_Avoid_: Activity type, discipline, mode

**Climbing**:
The one **Sport** for all climbing: outdoor routes, outdoor bouldering and gym bouldering.
_Avoid_: Bouldering (as a separate sport), rock climbing

**Main sport**:
The one **Sport** the **Player** chose; the app shapes itself around it.
_Avoid_: Primary sport, default sport, profile sport

**Guest sport**:
A **Sport** other than the **Main sport**, done for one workout; the **Main sport** does not change.
_Avoid_: Side sport, extra sport, cross-training

**Full sport**:
A **Sport** with its own setup branch, such as **Classes**. Lifting is the first.
_Avoid_: Deep sport, premium sport

**Basic sport**:
A **Sport** with only the shared basic flow and no setup branch.
_Avoid_: Simple sport, light sport

**Time sport**:
A **Sport** measured by the time on the clock: running, walking, cycling and home cardio.
_Avoid_: Cardio (as the name for all four), endurance sport

**Round**:
One block of a home cardio **Active workout** that the **Player** counts with a tap.
_Avoid_: Set, interval, lap

**Shared workout**:
Two **Players** in different places working out at the same time, each seeing the other's **Buddy**.
_Avoid_: Multiplayer session, co-op, party, lobby

**Partner**:
The other **Player** in a **Shared workout**.
_Avoid_: Friend, opponent, teammate

**Friend**:
A **Player** you added by username; you can invite a **Friend** to a **Shared workout**, where that person is your **Partner**.
_Avoid_: Follower, contact, buddy

**Account**:
The sign-in and username a **Player** makes to have **Friends** and a **Shared workout**; solo play has none.
_Avoid_: Profile (the **Player**'s own page in the app), user, login

**Class**:
A kind of **Player** inside one **Sport** (for lifting: the equipment they have). Only some **Sports** have classes.
_Avoid_: Role, type, archetype

**Buddy hub**:
The HOME scene before a workout starts, and the moment after FINISH, where the **Buddy** leads through the **Coach bubble** and the **Dialogue bar**.
_Avoid_: Home menu, dashboard, lobby

**Active workout**:
The workout scene between START WORKOUT and FINISH, where the **Sport**'s measures are logged.
_Avoid_: Session screen, workout mode

**Climb**:
One logged problem or route in a **Climbing** workout, with its grade, its tries and whether it was a **Send**.
_Avoid_: Set, ascent, attempt row

**Send**:
A **Climb** topped clean. A **Climb** given up is a no-send.
_Avoid_: Tick, completion, top

**Try**:
One go at a **Climb**, ending in a fall or a **Send**.
_Avoid_: Attempt (in the UI), rep

**Sport layer**:
The part of a scene that a **Sport** adds over the area's background: a path, track, road, mat or climbing wall.
_Avoid_: Sport scene, overlay, backdrop

**Move loop**:
The repeating animation of the **Buddy** doing the **Sport**; the idle loop is the **Buddy** at rest.
_Avoid_: Sprite cycle, workout animation

**Coach bubble**:
The speech bubble over the **Buddy** that shows one coach line at a time.
_Avoid_: Chat, tooltip, speech box

**Dialogue bar**:
The row of buttons at the bottom of the screen through which the **Player** answers the **Buddy**.
_Avoid_: Toolbar, action bar, menu

**Exercise card**:
The panel for one move in a lifting **Active workout**: its name, set rows, weight dials and reps slider.
_Avoid_: Card panel, exercise panel
