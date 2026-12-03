# Steal My Customers! — Game Design

## High concept

A multiplayer restaurant tycoon set on one shared, colorful street. Each player runs their own restaurant: customers arrive, sit down, order food, and pay. Players cook faster menus, expand seating, decorate, and compete by making rival customers leave early and come to their own restaurant instead.

- **Players:** 4 per server in Phase 1 (one plot each); 6–12 is the long-term target once plots scale.
- **Session:** 10–20 minutes, with persistent progression after persistence lands.
- **Camera:** third-person, street-level, with a zoomed overview for management.
- **Tone:** bright, playful, premium, low-stakes competition. Stealing customers should feel clever and satisfying, never punishing.

## Design pillars

1. **Readable at a glance.** Every restaurant shows owner, level, customer count, and active orders above it.
2. **The loop is hands-on.** Players physically move between stations, customers, and rivals — not just click UI buttons.
3. **Fast, legible feedback.** Money pops, food appears, customers visibly change mood, and every action has a sound and animation.
4. **Competition with counterplay.** Luring customers has cooldowns, range, and resistance from loyalty; targets can win them back.
5. **Premium presentation.** Stylized 3D, detailed restaurant environments, polished materials, attractive food, and smooth UI/character animation.

## Core loop

```
Customers arrive → seat/order → player cooks → serve → customer pays → money
      ▲                                                       │
      │                                                       ▼
      └──── loyalty / reputation ──── upgrades ──── bigger restaurant
                         │
                         ▼
              lure customers from rivals (and defend your own)
```

1. **Spawn:** the player receives a restaurant plot and starting money.
2. **Arrival:** NPC customers spawn at street entrances and choose a restaurant based on attraction, level, queue length, and reputation.
3. **Ordering:** a seated customer places an order from the restaurant's unlocked recipes.
4. **Cooking:** the player interacts with a station, starts a timed recipe, and collects the finished dish.
5. **Serving:** the player delivers the dish to the customer before patience runs out.
6. **Reward:** money and reputation are awarded; loyalty rises. Failed orders reduce loyalty and reputation.
7. **Reinvest:** buy upgrades (stations, seating, speed, attraction, decor).
8. **Compete:** lure a rival's waiting customer within range and cooldown; defend your own with loyalty and upgrades.
9. **Score:** leaderboard ranks by revenue, customers served, and restaurant level.

## Systems

### Restaurants

- One plot per player, assigned from `Workspace.RestaurantPlots` on join.
- State: owner, name, level, plot index, position, attraction, seating capacity.
- Upgrades are purchased server-side and visibly change the restaurant model and sign.

### Customers (NPCs)

- Lifecycle: `Entering → Seating → Waiting → Eating → Leaving`.
- Attributes: loyalty, patience, current order, home restaurant.
- Spawn interval and population cap come from `Balance.luau`.
- Choice of restaurant is weighted by attraction, reputation, queue length, and distance.
- Movement uses simple waypoints between street, seats, and exits; pathfinding can be added later without changing data contracts.

### Orders & menus

- Each unlocked recipe has a cost, sell price, prep time, required level, and station type.
- Orders are queued per restaurant and shown above the customer and in the HUD.
- Patience decays while waiting; expiry cancels the order and reduces loyalty.

### Kitchen

- Stations are typed (grill, prep counter, oven, drink station).
- A station runs one cooking job at a time with a server-authoritative ready time.
- Upgrades reduce cook time and increase parallel station count.

### Economy

- Money is earned only by serving orders. Recipe cost is deducted when cooking starts.
- All transactions go through `EconomyService`; no service writes money directly.
- Starting money allows a first recipe but not a full upgrade.

### Progression & upgrades

| Track | Effect |
| --- | --- |
| Seating | More simultaneous customers |
| Kitchen | Faster cooking, more active stations |
| Menu | Unlock higher-value recipes |
| Attraction | More customers choose your restaurant |
| Loyalty/Defense | Harder for rivals to lure your customers |

### Competition

- `LureCustomer` action targets a waiting customer at a rival restaurant.
- Success chance = base + reputation bonus − target loyalty − target defense, clamped.
- Requires range and cooldown; failure still consumes cooldown.
- Successful lure transfers the customer, resets their order, and awards reputation.
- Counterplay: loyalty recovery actions and defense upgrades.

### Reputation

- Gained from served orders, clean streaks, and successful lures.
- Lost from expired orders and losing customers.
- Improves customer arrival rate and lure chance.

### Leaderboard & match flow

- Live rankings by revenue, customers served, and restaurant level.
- `MatchService` owns phase transitions (lobby → active → results) so resets are centralized.

## Controls (proposed)

| Input | Action |
| --- | --- |
| `WASD` | Move |
| `E` | Interact with station / customer / upgrade stand |
| `F` | Lure targeted rival customer |
| `Tab` | Scoreboard |
| `1–4` | Quick-select recipe |
| `Q` | Restaurant management panel |

Mobile gets equivalent touch buttons; UI must be responsive from the start.

## UX & feedback

- Floating `+$` numbers and dish icons over served customers.
- Overhead signs: owner name, level, customer count, active orders.
- HUD: money, reputation, queue, station timers, lure cooldown.
- Order markers above customers with patience ring.
- Toast notifications from `Notify`; success/fail animations for lures.
- First-time onboarding hints during the first 60 seconds.

## Visual direction

- **Style:** premium colorful stylized 3D — soft shapes, saturated but harmonious palette, clean silhouettes.
- **Environments:** detailed restaurant interiors and facades with distinct themes, signage, lighting, and props; no default-block look.
- **Materials:** consistent material language (brushed metal, warm wood, glass, neon accents), deliberate color coding per restaurant.
- **Food:** attractive, exaggeratedly readable models with strong color contrast and small idle animations.
- **Characters:** stylized customers with expressive state indicators (patience ring, mood).
- **UI:** professional, mobile-friendly, consistent spacing/typography, animated transitions, no raw default Roblox dialogs.
- **Animation:** smooth TweenService-driven transitions for UI and dish movement; lightweight idle/action animations for characters.
- **Performance:** reuse models, cap effects, avoid per-frame UI rebuilds; batch state updates.

### Implemented environment (visual redesign)

Built procedurally at runtime by `EnvironmentBuilder.luau`:

- **Central plaza:** patterned pavement, a glowing fountain centerpiece, six trees, six flower beds, four benches with bins, seven street lamps, and a district sign.
- **Roads:** a road with dashed centre line, two sidewalks, and four coloured paths linking the plaza to each plot.
- **Restaurants:** four plots with distinct accent colours, glass windows, doors, striped awnings, roofs, branded billboard signs, counters, grills, outdoor seating, planters, and warm interior lighting. Front walls are open/low so third-person cameras are not obstructed.
- **Upgrade visuals:** level 2 adds neon trim, string lights, a planter and extra lighting; level 3 adds a lit sign panel, roof trim and a rooftop gem. All are rebuilt from the player's level.
- **Feedback:** floating reward popups and customer-arrival callouts are rendered client-side by `FeedbackController.luau`.
- **Assets:** procedural primitive geometry only. No custom meshes or textures are claimed to exist.

## Audio direction

- Warm, upbeat street ambience; distinct sfx for order placed, cooking start/complete, coin reward, lure success/fail.
- Volume defaults conservative; all sounds owned by the client and triggered from state changes.

## Scope control

**In for Phase 1:** one street, 4 plots, exactly one burger recipe, one grill station, one NPC customer per restaurant, ordering/cooking/serving, coins, one upgrade track, HUD.

**In for the full v1:** 3–5 recipes, multiple station types, 3 upgrade tracks, lure with cooldown, reputation, leaderboard.

**Out for v1:** multiple maps, franchises, guilds, trading, pets, monetization, complex pathfinding, full cosmetic catalog. Revisit after the core loop is fun.

## Definition of done — first playable version

A player can join, receive a restaurant, watch an NPC arrive and place an order, cook and serve the dish for money, buy one upgrade that visibly improves the restaurant, lure a rival's customer with server-validated rules, and see their score update — with no client-side authority over money, orders, or outcomes.
