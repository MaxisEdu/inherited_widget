# InheritedWidget-driven State Architecture (README)

This document explains the architecture and execution flow of an `InheritedWidget`-based state system where **the provider drives updates**.


**Classes**

- ApiProvider
→ Where the provider lives

- _ApiProviderState
→ What changes, when, and why

- _ApiInherited
→ Who should be notified

- ApiProviderController
→ What consumers are allowed to do

---

## 0. `_ApiProviderState extends State<ApiProvider>`

**Fields**
- `Api _api`
- `int _version`
- `late final ApiProviderController _controller`

**Responsibilities**
- Owns **all mutable state**
- Is the **only place that calls `setState`**
- Instantiates the `ApiProviderController`, passing a callback:
  ```dart
  () => setState(() => _version++)
  ```
- Rebuilds `_ApiInherited` when state changes

This class is the **engine of the system**.  
Everything else either **exposes** or **reacts** to what happens here.

---

## 1. `ApiProviderController`

```dart
final Api api;
final VoidCallback _notify;

Future<void> fetchDateAndTime()
```

**Role**
- Serves as the **public interface consumers use**
- Widgets can:
  - read `api`
  - call `fetchDateAndTime()`
- Holds a private `_notify` callback
- `_notify` is invoked inside `fetchDateAndTime()`

This allows UI widgets to trigger actions (like `fetchDateAndTime`) **without knowing anything about Flutter state, rebuilds, or `setState`**.

---

## 2. `ApiProvider extends StatefulWidget`

```dart
final Widget child;

static ApiProviderController of(BuildContext context)
@override
State<ApiProvider> createState()
```

**Role**
- A `StatefulWidget` that sits near the top of the widget tree
- Its **only job** is to host `_ApiProviderState`
- Contains no business logic

---

## 3. `_ApiInherited extends InheritedWidget`

```dart
final ApiProviderController controller;
final int version;

@override
bool updateShouldNotify(_ApiInherited oldWidget)
```

**Role**
- Carries immutable snapshots of:
  - the controller reference
  - the current version
- Handles **dependency tracking**
- Decides whether dependents rebuild

---

## Final Takeaway

This architecture works because:

- `_ApiProviderState` owns mutation  
- `_ApiInherited` owns dependency tracking  
- `ApiProviderController` owns the public API  
- `InheritedWidget` reacts only to **replacement**, not mutation  

---

# Part 1: The Setup (Initial Build)

### Initialization
`ApiProvider` is placed at the root of the widget tree (or high enough to wrap the screens that need it).

### State Creation
`_ApiProviderState` is created:
- Instantiates the long-lived `Api` object
- Sets the initial `_version` to `0`

### Controller Binding
An `ApiProviderController` is created **once**:
- Receives a reference to `Api`
- Receives a private `_notify` callback pointing to:
  ```dart
  setState(() => _version++)
  ```

### Inheritance Layer
The `build` method returns an `_ApiInherited` widget.
This widget *carries* the controller and the current version number down the tree.

### The Hook
Any child widget calls:

```dart
ApiProvider.of(context)
```

This does two things:
1. Retrieves the controller
2. Registers the widget as a dependent (via `dependOnInheritedWidgetOfExactType`)

---

# Part 2: The Tap Sequence (User Interaction)

### User Action
The user taps a button that executes:

```dart
ApiProvider.of(context).fetchDateAndTime()
```

### Logic Execution
`ApiProviderController` receives the command and calls:

```dart
api.getDateAndTime()
```

### Async Waiting
The controller awaits the API response.
- UI remains responsive
- Nothing rebuilds yet

### The Trigger
Once the data arrives, the controller calls:

```dart
_notify()
```

### State Update
Execution moves back into `_ApiProviderState`:

```dart
setState(() => _version++)
```

- `_version` increments (e.g. `0 → 1`)
- Flutter schedules a rebuild of the provider

### Rebuild Phase
`_ApiProviderState.build()` runs again and creates a **new** `_ApiInherited` instance with the updated version.

### Change Detection
Flutter calls:

```dart
updateShouldNotify(oldWidget)
```

Because `version != oldWidget.version`, it returns `true`.

### UI Refresh
Flutter finds **every widget that previously called `of(context)`**, marks them dirty, and rebuilds them.
They now read the fresh API data through the controller.

---

## Questions & Answers

### 1. Is `updateShouldNotify` called implicitly?

Yes.

- You never call it yourself
- `setState` triggers a rebuild
- Flutter notices the `InheritedWidget` at that position was replaced
- Flutter automatically calls `updateShouldNotify`, passing the old widget

---

### 2. What guarantees `Api` and `Controller` are instantiated once?

The **lifecycle of a `State` object**.

- `_ApiProviderState` is created once and persists
- `Api` is a `final` field on the state
- `ApiProviderController` is `late final` and initialized exactly once

Even though `build()` runs many times, the `State` object (and its fields) persist.

---

### 3. Why is an integer `version` more efficient?

Using an integer like `_version` is a common **signal-based reactivity** pattern:

- **Decoupling logic from UI**  
  The `InheritedWidget` doesn’t need to know *what* changed, only that *something* changed.

- **Avoiding deep comparisons**  
  Deep object comparisons are slow and error-prone, especially with mutation.

- **Identity vs value**  
  The controller instance never changes, so identity checks would always fail to detect updates.

- **Predictability**  
  The version acts as a deterministic “dirty flag,” giving precise control over rebuilds.

---

## Summary

This pattern demonstrates how to make `InheritedWidget` **truly drive updates** by:

- Centralizing mutation in state
- Broadcasting changes through widget replacement
- Rebuilding only registered dependents
- Keeping UI widgets completely decoupled from state mechanics
