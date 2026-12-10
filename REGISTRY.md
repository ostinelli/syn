# Coming from Elixir's Registry

Elixir's `Registry` works within a single node. As soon as your application runs on several nodes, and a process
on one node needs to find a process on another, you need a registry that spans the cluster. That is what Syn is.

Most of what you do with `Registry` has a direct counterpart in Syn, so moving over is mostly a matter of renaming
calls. This guide puts them side by side.

## What you get

* **Lookups across the cluster.** A process registered on one node can be found, called and sent messages from any
  other node.
* **Pub/sub across the cluster.** `:syn.publish/3` reaches every member of a group, wherever it runs.
  `:syn.multi_call/4` sends a request to every member and collects their replies.
* **Nodes that come and go.** When a node joins, it receives the entries of the others. When a node goes down, its
  processes are removed everywhere. After a network split, Syn merges the two sides back together.
* **Events for the whole cluster.** Your event handler hears about entries on every node, including those that go
  away because their node went down.
* **Fast writes.** Syn chooses availability over consistency, so a write doesn't wait for the other nodes to agree.
* **Local views when you need them.** `:syn.local_members/2`, `:syn.local_publish/3` and the per-node counts give
  you only the current node's share.

## How the concepts map

* **A Scope plays the role of a registry.** Instead of starting a `Registry` in your supervision tree, you list the
  Scope in Syn's configuration, on every node that should share it.
* **Unique keys are Syn's registry. Duplicate keys are Syn's process groups.**
* **A value is the metadata** Syn stores next to the process.
* **Entries are eventually consistent.** Another node sees a registration shortly after it happens, not at the
  same instant, and two nodes can briefly disagree. See [Designing for a cluster](#designing-for-a-cluster).
* **Syn monitors processes, it doesn't link to them.** When a registered process dies, Syn removes it. Nothing stops
  your processes when something in Syn restarts.

## Setting up

With `Registry`:

```elixir
children = [
  {Registry, keys: :unique, name: MyApp.Registry}
]
```

With Syn, in your configuration:

```elixir
config :syn,
  scopes: [:my_app]
```

Or at runtime with `:syn.add_node_to_scopes([:my_app])`. A node stays in a Scope for as long as it runs. One Scope
gives you both a registry and process groups, so you don't need a separate one for unique and duplicate keys.

## Unique keys

| `Registry` | Syn |
|---|---|
| `Registry.register(R, key, value)` | `:syn.register(scope, key, self(), value)` |
| `Registry.lookup(R, key)` | `:syn.lookup(scope, key)` |
| `Registry.unregister(R, key)` | `:syn.unregister(scope, key)` |
| `Registry.update_value(R, key, fun)` | `:syn.update_registry(scope, key, fn _pid, value -> fun.(value) end)` |
| `Registry.keys(R, pid)` | `:syn.registered_names(scope, pid)` |
| `Registry.select(R, spec)` | `:syn.registry_select(scope, spec)` |
| `Registry.count(R)` | `:syn.registry_count(scope)` |

What to watch for:

* `:syn.lookup/2` returns `{pid, value}` or `:undefined`, not a list.
* `:syn.registered_names/2` returns `{key, value}` pairs, not just keys.
* Registering a key that another process holds returns `{:error, :taken}`.
* Registering a key the process already holds succeeds and replaces the value. `Registry` refuses with
  `{:error, {:already_registered, pid}}`.
* Any process can register another process, and any process can unregister any key. `Registry` only lets a process
  register and unregister itself. Turn on [`strict_mode`](options.html#strict_mode) to make `register` and `join`
  only accept `self()`. `unregister` and `leave` stay open to any process.
* Match specs for `:syn.registry_select/2` work on `{key, pid, value}`, the same shape as `Registry.select/2`.

## Naming processes with `:via`

Replace `{:via, Registry, {MyApp.Registry, key}}` with `{:via, :syn, {:my_app, key}}`:

```elixir
GenServer.start_link(MyServer, [], name: {:via, :syn, {:my_app, "device-42"}})
GenServer.call({:via, :syn, {:my_app, "device-42"}}, :ping)
```

To give the process a value, use `{:via, :syn, {:my_app, "device-42", value}}`. As with `Registry`, starting a second
process under a name that is taken returns `{:error, {:already_started, pid}}`.

## Duplicate keys

| `Registry` | Syn |
|---|---|
| `Registry.register(R, key, value)` | `:syn.join(scope, key, self(), value)` |
| `Registry.lookup(R, key)` | `:syn.members(scope, key)` |
| `Registry.values(R, key, pid)` | `:syn.member(scope, key, pid)` |
| `Registry.unregister(R, key)` | `:syn.leave(scope, key, self())` |
| `Registry.keys(R, pid)` | `:syn.joined_groups(scope, pid)` |
| `Registry.count(R)` | `:syn.group_entries(scope) \|> length()` |
| `Registry.select(R, spec)` | `:syn.group_entries(scope)`, then filter in Elixir |

The main difference: a process is in a group at most once. Joining again replaces its value. With `Registry`, a
process that registers the same duplicate key twice has two entries. If you need several values, keep them in a
list or a map as the value, or use one group per value.

`:syn.member/3` returns `{pid, value}` or `:undefined`, not a list.

## Dispatching and pub/sub

The usual `Registry` pub/sub:

```elixir
Registry.dispatch(MyApp.Registry, "topic", fn entries ->
  for {pid, _} <- entries, do: send(pid, {:broadcast, message})
end)
```

With Syn:

```elixir
:syn.publish(:my_app, "topic", {:broadcast, message})
```

This reaches every member of the group, on every node. `:syn.local_publish/3` only reaches the members on the
current node. To send a message to every member and collect their replies, use `:syn.multi_call/4`. For anything
else, read `:syn.members/2` and go through the list yourself.

## Listeners

`Registry`'s `:listeners` option has a counterpart in [`syn_event_handler`](syn_event_handler.html): a module whose
callbacks, such as `on_process_registered/5` and `on_process_left/5`, run whenever an entry is added or removed. You
can give a Scope its own module:

```elixir
config :syn,
  scopes: [{:my_app, %{event_handler: MyApp.SynEvents}}]
```

The callbacks run on every node of the Scope, including for processes on other nodes, and for entries that come and
go because nodes connect or disconnect. They run inside Syn's own process for the Scope, so keep them short. To
act on an event with Syn, send a message to another process and let it do the work.

## Other `Registry` features

A few `Registry` features are tied to one node. In a cluster you get the same result in other ways:

* **Registry metadata** (`meta/2`, `put_meta/3`): use your application's configuration or `:persistent_term`.
* **`lock/3`**: use a process that serializes the work, or `:global.trans/2` for a lock that holds across the
  cluster.
* **`match/4` and `count_match/4`**: for unique keys, `:syn.registry_select/2` does it in one step. For groups, read
  the members and match them in Elixir.
* **Partitions**: to spread the load, split your keys over several Scopes.
* **Stopping registered processes with the registry**: Syn monitors processes and doesn't link to them, so your
  supervision tree alone decides when they stop.

## Designing for a cluster

A registry that spans several nodes can't behave exactly like one that lives on a single node. Syn keeps working
when nodes are slow or unreachable, and these are the things to design for:

* **Reads show what the current node knows.** A registration on another node shows up here a moment later.
* **Two nodes can register the same key at the same moment.** Both get `:ok`. Syn then keeps one of the two
  processes and, by default, kills the other with `exit(pid, {:syn_resolve_kill, key, value})`. A process that traps
  exits survives, but loses the key. You can choose which process to keep, and what happens to the other, with the
  `resolve_registry_conflict/4` callback of [`syn_event_handler`](syn_event_handler.html).
* **Supervised processes with a `:via` name need care.** When a process loses a conflict and its supervisor restarts
  it, the name is taken, and the start fails with `{:error, {:already_started, pid}}`. The supervisor counts that as
  a failure. The name is checked before `init/1` runs, so handle it in the child's `start_link`, by turning
  `{:error, {:already_started, _}}` into `:ignore`, or make the child `:temporary`.
* **Results can contain pids on other nodes.** You can send to them, call them and monitor them, but
  `Process.alive?/1`, `Process.info/1` and other local-only functions raise on them.
* **During a network split, each side forgets the other's processes.** They come back when the nodes reconnect, and
  keys registered on both sides meanwhile are resolved as above.
* **Every node stores every entry, and every write is sent to every node of the Scope.**
* **Start distribution before you register anything.** Entries registered before the node has a name are not shared
  with other nodes.

Writes go through the Scope's process, which handles them one at a time and shares them with the other nodes.
`Registry` writes to ETS directly from the calling process, so it writes faster. Lookups read ETS directly in both.
If your application only ever runs on one node, `Registry` is the simpler choice. Syn is for when it doesn't.
