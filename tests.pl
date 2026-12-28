% Plays the game through its commands. Run from the repository root:
%   swipl -g run_tests -t halt tests.pl

:- use_module(library(plunit)).
:- use_module(src/main).
:- use_module(src/state).
:- use_module(src/world).

% Runs a command and returns what the player reads.
output(Command, Text) :-
    with_output_to(string(Text), Command).

says(Command, Expected) :-
    output(Command, Text),
    once(sub_string(Text, _, _, _, Expected)).

% Runs commands in order, without printing.
play(Commands) :-
    forall(member(Command, Commands), output(Command, _)).

new_game :-
    play([start]).

get_compass       :- play([take(compass)]).
get_map_fragment  :- play([w, w, w, n, take(map_fragment)]).
get_mine_detector :- play([s, s, s, s, e, take(mine_detector)]).
get_shovel        :- play([s, s, s, w, w, w, w, take(shovel)]).
get_stick         :- play([e, e, e, e, e, e, e, e, take(stick)]).
get_wire_cutters  :- play([s, s, s, s, s, s, w, w, w, s, take(wire_cutters)]).
go_to_missile     :- play([n, n, n, n, e]).

% Each item is reached from where the one before it was found.
collect_everything :-
    get_compass,
    get_map_fragment,
    get_mine_detector,
    get_shovel,
    get_stick,
    get_wire_cutters.

:- begin_tests(world).

test(map_is_15_by_15, Count == 225) :-
    aggregate_all(count, biome(_, _, _), Count).

test(map_has_six_biomes, Biomes == [beach, forest, meadow, minefield, rocks, sea]) :-
    setof(Biome, X^Y^biome(X, Y, Biome), Biomes).

:- end_tests(world).

:- begin_tests(movement).

test(walking_changes_position, [setup(new_game), true(X-Y == 7-2)]) :-
    play([s, w]),
    i_am_at(X, Y).

test(leaving_the_map_is_refused, [setup(new_game), true(X-Y == 8-0)]) :-
    play([n]),
    says(n, "You cannot walk that way."),
    i_am_at(X, Y).

test(sea_must_be_swum, [setup(new_game), true(X-Y == 11-0)]) :-
    play([e, e, n]),
    says(e, "Use swim(Direction)"),
    i_am_at(10, 0),
    says(swim(e), "You swim through the water..."),
    i_am_at(X, Y).

test(swimming_on_land_is_refused, [setup(new_game), true(X-Y == 8-1)]) :-
    says(swim(s), "You cannot swim that way."),
    i_am_at(X, Y).

test(where_needs_the_compass, setup(new_game)) :-
    says(where, "Without the compass"),
    get_compass,
    says(where, "(8, 1)").

:- end_tests(movement).

:- begin_tests(items).

test(taking_moves_an_item_to_the_inventory, setup(new_game)) :-
    says(inventory, "You are not holding anything."),
    get_compass,
    says(inventory, "compass (kompas)"),
    \+ at(compass, _, _).

test(taking_an_item_that_is_elsewhere_is_refused, setup(new_game)) :-
    says(take(shovel), "I do not see that here."),
    \+ holding(shovel).

test(dropping_leaves_an_item_on_the_tile, [setup(new_game), true(X-Y == 8-2)]) :-
    get_compass,
    play([s, drop(compass)]),
    \+ holding(compass),
    at(compass, X, Y).

test(a_hole_stays_after_leaving, setup(new_game)) :-
    get_compass, get_map_fragment, get_mine_detector, get_shovel,
    play([use(shovel), e]),
    says(w, "There is a deep hole dug in the sand here.").

:- end_tests(items).

:- begin_tests(minefield).

test(crossing_without_the_detector_is_deadly, setup(new_game)) :-
    play([s, s, s, s, s, s, s, s, w]),
    says(w, "YOU HAVE DIED"),
    says(look, "You are dead."),
    says(take(compass), "You are dead.").

test(crossing_with_the_detector_is_safe, [setup(new_game), true(Biome == minefield)]) :-
    get_compass, get_map_fragment, get_mine_detector,
    play([s, s, s, s, s]),
    i_am_at(X, Y),
    biome(X, Y, Biome),
    \+ dead.

% The wire cutters are on the south shore, which must not be reachable by sea.
test(coming_ashore_from_the_east_is_deadly, setup(new_game)) :-
    play([s, s, s, s, s, s, s, s, s, s, e, e, s, s, swim(s)]),
    i_am_at(10, 14),
    says(swim(w), "You cannot swim that way."),
    says(w, "YOU HAVE DIED").

test(coming_ashore_from_the_west_is_deadly, setup(new_game)) :-
    play([w, w, w, w, s, s, s, s, s, s, s, s, s, s, s, w, s, swim(s)]),
    i_am_at(3, 14),
    says(swim(e), "You cannot swim that way."),
    says(e, "YOU HAVE DIED").

:- end_tests(minefield).

:- begin_tests(missile).

test(full_playthrough_wins, setup(new_game)) :-
    collect_everything,
    go_to_missile,
    play([use(shovel)]),
    says(use(stick), "YOU HAVE DEACTIVATED PUSZKA PANDORY"),
    says(n, "You have already won the game.").

test(the_missile_must_be_dug_up_first, setup(new_game)) :-
    collect_everything,
    go_to_missile,
    says(use(stick), "You should dig here."),
    \+ won.

test(wire_cutters_alone_hint_at_the_stick, setup(new_game)) :-
    collect_everything,
    go_to_missile,
    play([use(shovel), drop(stick)]),
    says(use(wire_cutters), "a stick perhaps"),
    \+ won.

test(restart_resets_the_world, [setup(new_game), true(X-Y == 8-1)]) :-
    collect_everything,
    go_to_missile,
    play([use(shovel), use(stick), restart]),
    \+ won,
    \+ missile_exposed,
    \+ holding(_),
    i_am_at(X, Y).

:- end_tests(missile).
