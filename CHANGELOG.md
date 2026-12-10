# Changelog

## 3.7.0 (2026-12-10)

### Upgrading
Nodes running this version and nodes running 3.6.0 sync with each other. Until every node of a Scope runs this
version, don't give `register/4` or `join/4` metadata that is a function or a tuple tagged `'$syn_meta'`. Called on
a 3.6.0 node, they still take a function for an update function. Called on this version for a process that runs on a
3.6.0 node, they store such metadata as `{'$syn_meta', Meta}`, and every node of the Scope returns it that way.

### Added
* `registered_names/2` and `joined_groups/2` return the names and the groups of a process, with their metadata.
* `registry_select/2` and `registry_select_count/2` run a match specification over the `{Name, Pid, Meta}` entries of
  a Scope's registry.
* `group_entries/1` returns every member of every group of a Scope, as `{GroupName, Pid, Meta}` tuples.
* A guide for Elixir users coming from `Registry`.

### Fixed
* `register/4` and `join/4` took a function given as metadata for an update function, and called it instead of
  storing it.

## 3.6.0 (2026-12-08)

### Upgrading
The `syn` application has to be restarted to run this version: its code can't be loaded into a running 3.5.0 node.
A 3.5.0 node keeps reading the group names that hold a float, `'_'`, an atom that starts with `$` or a map the way
it did.
Nodes running this version and nodes running 3.5.0 sync with each other.

### Added
* A Scope can have its own event handler module: `syn:add_node_to_scopes([{Scope, #{event_handler => Module}}])`, or
  the same `{Scope, Options}` in the `scopes` configuration variable. Syn uses the module for all of the callbacks of
  the Scope, conflict resolution included, in place of the module set for the node. A library that uses Syn can bring
  the event handler of its own Scopes ([#91](https://github.com/ostinelli/syn/issues/91)). The `scopes` key of the
  environment holds such a Scope as the `{Scope, Options}` tuple; `syn:node_scopes/0` returns its name.

### Fixed
* Two calls to `add_node_to_scopes/1` at the same time could leave one of the Scopes out of the ones that Syn
  starts again after a restart of its supervisor. `add_node_to_scopes/1` raises an error for a Scope that doesn't
  start, which it returned `ok` for and kept among the Scopes of the node.
* A group name that holds `'_'`, an atom that starts with `$` such as `'$1'`, or a map was read as a pattern:
  `syn:members(Scope, '_')` returned the members of every group, `{'$1', b}` matched the group `{a, b}`, and
  `#{k => 1}` matched the group `#{k => 1, j => 2}`. This affected `members/2`, `member/3`, `member_count/2,3`,
  `local_members/2`, `local_member_count/2`, `publish/3`, `local_publish/3` and `multi_call/3,4`. These names are
  groups like any other.
* Two group names that compare equal without matching, such as `1` and `1.0`, were one group for some calls and two
  for others. A process that joined both was only in the last one, `is_member/3` and `members/2` disagreed,
  leaving one left the other, and `group_names/1,2` and `group_count/1,2` counted the two as one. They are two
  groups, as they are two names in the registry.
* Registering a process with a name that holds `'_'`, an atom that starts with `$`, or a map made the node lose
  track of the other names of the process that the pattern matched. Unregistering such a name removed these other
  names from the node without telling the other nodes, and could stop the node from noticing that the process died.
* `member_count/3`, `group_count/2`, `group_names/2` and `registry_count/2` counted every node when the node given
  was `'_'`. `member/3` takes a pid only.
* A scope process that was killed while it unregistered a name could leave the name tied to its process. If
  another process registered the name later, it lost it when the first process died. The scope process that takes
  over keeps the registration, as if the call to unregister had not been made.

### Changed
* Registering, updating and unregistering a name take the same time however many names the process has. With
  20,000 names on one process a call took about 0.7 ms, and takes about 3 μs.
  When a process that has many names dies, the callbacks for its names are called in the order of the names.
  Removing the name of a process that dies takes about 0.4 μs more.

## 3.5.0 (2026-11-28)

### Upgrading
Syn 3.5 nodes don't sync with nodes running Syn 3.4 or earlier. A cluster that runs both versions behaves as two
separate clusters, and the same name can be registered once on each side. See
[Upgrading to 3.5 from an earlier version](README.md#upgrading-to-35-from-an-earlier-version) in the README.

A 3.5 node logs a warning with the event `incompatible_version` for every message it gets from a node running another
version.

### Fixed
* After a net split in which some nodes still saw each other, a name could stay missing on one node while every other
  node had it ([#96](https://github.com/ostinelli/syn/issues/96), [#92](https://github.com/ostinelli/syn/issues/92)).
  Every node keeps the registrations that each of the other nodes sent it. When the process it shows for a name goes
  away, for any reason, it shows the next one.
* An unregistration that arrived late could remove a more recent registration of the same name made on another node.
  A node only applies what comes from the node that runs the process.
* A registration or a group join called for a process on another node could be undone by an older snapshot of that
  node.
* Syncing with a node that holds many entries was slow: the time grew with the square of their number
  ([#90](https://github.com/ostinelli/syn/pull/90)).

### Changed
* Conflict resolution, order of the arguments. `resolve_registry_conflict/4` gets the two registrations in the same
  order on both nodes. The first one is the registration of the process running on the node whose name sorts first.
  In 3.4 the first one was the other node's and the second one the local node's. A custom resolution that relies on
  the position of the local process gives different results.
* Conflict resolution, who acts. The node whose process loses drops it and tells the other nodes. The node whose
  process wins does nothing, and the time of its registration doesn't change. In 3.4 that node gave the registration
  a new time and sent it again.
* Callbacks, when two nodes hold the same name. A node that runs neither process shows the most recent registration.
  If that one goes away, it shows the other one, and `on_process_registered/5` for it gets the same reason as
  `on_process_unregistered/5` for the one that went.
* Callbacks, when a node leaves. Its entries are out of the registry by the time `on_process_unregistered/5` runs for
  them. A lookup from the callback doesn't return them.
* Calls for a process on another node. The node that runs the process does the registration, update, unregistration,
  join or leave. The calling node applies the result in order with everything else that node sends it, before the
  call returns.
* Hidden nodes take no part in syncing. A call from a hidden node for a process on another node works, but the
  hidden node doesn't show the result.
* A node that stops reading from its connections, for example during a long pause, doesn't slow down what the other
  nodes send each other.
* When a scope process restarts, the other nodes drop the data of the old one as soon as the new one contacts them.
* Tested on OTP 27, 28 and 29.

## 3.4.2 (2026-06-22)

### Fixed
* When two nodes sync, a node drops the entries it had from the other node that the other node doesn't hold anymore,
  in the registry and in process groups. The callbacks for them get the reason
  `{syn_remote_scope_node_up, Scope, Node}`.

## 3.4.1 (2026-03-22)

### Fixed
* `update_registry/3` returns `{error, undefined}` for a name that isn't registered on the process' node. It returned
  a value in another format.
* When two registrations in conflict have the same time, the default resolution keeps the same process on both
  nodes.
* A scope process logs and ignores a cast it doesn't know, instead of crashing.
* When `syn_backbone` crashes, the scope processes restart after it, since they depend on its tables.
* Corrections to specs and to the documentation.

### Changed
* Broadcasts to the other nodes build a smaller message.

## 3.4.0 (2026-02-13)

### Fixed
* `lookup/2` doesn't return a process of the local node that died and whose entry isn't removed yet
  ([#48](https://github.com/ostinelli/syn/issues/48), [#83](https://github.com/ostinelli/syn/pull/83)).
* A node could keep an entry for a process that had died while the two nodes were syncing. The data a node sends when
  syncing and the changes that follow go through the same process, so that they arrive in the order they were sent
  ([#87](https://github.com/ostinelli/syn/pull/87)).
* A node could keep an entry for a process that lost a conflict during a sync. The node whose process loses tells the
  other nodes. Found by Graham Hay with a TLA+ model.
* Corrections to specs ([#77](https://github.com/ostinelli/syn/pull/77),
  [#79](https://github.com/ostinelli/syn/pull/79)) and to the documentation
  ([#82](https://github.com/ostinelli/syn/pull/82)).

### Changed
* Logs go through Erlang's `logger`, as reports.

### Added
* Property tests for the registry and for process groups, and a TLA+ model of the registry in `test/tla`.

## 3.3.0 (2022-04-19)

### Added
* The callbacks `on_registry_process_updated/6` and `on_group_process_updated/6`, which also get the previous
  metadata.

## 3.2.2 (2022-02-23)

### Added
* `member_count/2`, `member_count/3` and `local_member_count/2`
  ([#69](https://github.com/ostinelli/syn/pull/69)).

## 3.2.1 (2022-01-08)

### Added
* Via tuples can carry metadata ([#68](https://github.com/ostinelli/syn/pull/68)).

### Fixed
* Registering a process again with the same metadata returns `ok`. It failed with a missing clause.
* An error in the function passed to `update_registry/3` or `update_member/4` is raised in the calling process.
* The update callbacks aren't called when the update doesn't change the metadata.

## 3.2.0 (2021-12-18)

### Added
* `update_registry/3` and `update_member/4`, to update the metadata of a registered process or of a group member with
  a function.
* `member/3`.

## 3.1.0 (2021-12-10)

### Added
* The `strict_mode` option. See [Options](OPTIONS.md).

## 3.0.1 (2021-11-01)

### Fixed
* The specs of the registry callbacks.

## 3.0.0 (2021-10-24)
First v3 commit.
