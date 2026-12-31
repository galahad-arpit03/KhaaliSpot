# KhaaliSpot: Product Plan

**Your parking space is empty while you are at work. Rent it out for those hours.**

KhaaliSpot is a marketplace for time-bound parking in Indian metros. Owners list the hours their space sits empty, for example 11 am to 6 pm on weekdays. Verified drivers nearby pay to use it.

> Status: app preview built, backend not started. Prices and targets marked *(assumption)* are starting guesses to test. Trademark and domain checks for the name are still to be done.
>
> App build phases: [MOBILE_APP_PLAN.md](MOBILE_APP_PLAN.md)

## 1. The problem

| Who | Problem |
|---|---|
| **Space owner** | Pays for parking all day, but the space is empty during office hours |
| **Driver** | Circles for parking near offices, hospitals, markets and metro stations, or parks illegally and risks a fine or towing |
| **Housing society** | Has scarce parking on paper and empty bays every afternoon, with no controlled way to use them |

Homes empty out just as nearby workplaces fill up. The same bay can serve both, provided the owner always gets it back on time.

## 2. The solution

1. The owner lists a space with photos, vehicle size, available hours and price.
2. KhaaliSpot verifies the owner's right to rent it and gets society approval where needed.
3. A driver searches by destination and time, then pays in the app.
4. The guard checks the booking by QR code or OTP. The vehicle number must match.
5. The driver leaves on time, and the owner is paid by UPI or bank transfer.

### Start with weekday passes, not hourly parking

The first product should be a **monthly weekday pass**: the same driver, car and space, Monday to Friday. Hourly booking comes later.

- Guards and residents see a known car instead of a new stranger each day.
- Owners get predictable income.
- One sale covers about 22 parking days, so support and acquisition cost less per day.
- Fewer spaces are needed to launch. Hourly booking needs dense supply before a search reliably finds anything.

## 3. Who it is for

**Drivers, in order of priority**
1. Office commuters without company parking
2. Metro and train commuters who park near the station
3. Staff at hospitals, colleges and shops
4. Later: short-stay visitors, who need hourly booking

**Spaces, easiest to launch first**

| Type | Why | Main obstacle |
|---|---|---|
| Independent houses and private plots | One decision-maker | Fewer in dense areas |
| Small offices, shops, clinics | Usually free at night and on weekends | Landlord's consent |
| Housing societies | Largest pool, one approval can open many bays | Rules, security, committee approval |

## 4. The hard problems

These decide whether the business works. The app itself is the easier part.

### Is the owner allowed to rent it out?

This is the biggest risk. "I pay for it" does not always mean "I can sublet it".

- In Maharashtra, commentary on the model bye-laws describes society parking as a common area [owned by the society, not the individual member](https://moneylife.in/article/housing-society-problems-and-solutions-parking-issues/75733.html).
- Views on renting to outsiders conflict. Some experts say it is not allowed. Others describe renting *unallotted* spaces to outsiders once members' needs are met. [New draft bye-laws](https://www.moneylife.in/article/maharashtra-puts-draft-model-byelaws-for-housing-societies-up-for-public-comments-what-is-set-to-change/81379.html) have also been published for comment.
- Rules differ by state, society and lease.

**Product rule:** no space in a society goes live without written society approval. Tenants also need their landlord's consent. The society gets a share of each booking, so it has a reason to say yes. Get a cooperative-housing lawyer's opinion before signing the first society.

### What if the owner comes home and a car is still there?

One such evening can lose an owner for good.

- Bookings end **30 minutes before** the owner's stated return time.
- Drivers get reminders 60 and 15 minutes before the end.
- Late fees rise with each 15 minutes, and repeat offenders are removed.
- The owner gets a nearby backup space or a fixed payout.
- Owners returning early must give notice. The driver is then moved or refunded.

### Will residents and guards accept outsiders?

- Drivers complete identity, licence and vehicle registration checks.
- Entry is limited to one vehicle, one bay and one time window.
- Guards use a simple web page or OTP, with a printed list as fallback.
- Societies can set hours, cap outside cars, block a driver or pause access.

### What if something is damaged?

- Drivers take time-stamped photos on entry and exit.
- Terms state who is liable for the car, the property and theft.
- Insurance cover must be priced with an insurer **before** launch. Do not advertise protection until a policy exists.

### What if owners and drivers go around the app?

This is a real risk with monthly passes. The defence is value they lose by leaving: gate access, backup spaces, dispute handling, automatic payouts and society approval that applies only to app bookings.

## 5. Features

### MVP

| Driver | Owner | Society / guard | Admin |
|---|---|---|---|
| Phone OTP login and verification | List a space, hours and price | Approve spaces and set rules | Verify users and spaces |
| Map search by destination and time | Pause or block dates | View today's expected vehicles | Manage bookings and refunds |
| Weekday and monthly passes | Bookings and earnings | Check in and out by QR or OTP | Handle disputes |
| UPI and card payment | UPI or bank payout | Report a problem | Late and no-show alerts |
| Directions, extend, get help | Report a problem | View society earnings | Basic metrics |

### Later

- Hourly and instant booking
- Suggested prices based on demand
- Employer accounts for staff parking
- FASTag, number-plate camera or smart-barrier entry
- EV charging at the space
- Night and weekend parking in office lots

**Not in the MVP:** hardware, dynamic pricing, valet, in-app chat and multiple cities.

## 6. Booking rules

`Requested → Confirmed → Checked in → Completed`

Exceptions: `Cancelled`, `No-show`, `Overstayed`, `Disputed`

| Situation | Starting policy *(assumption)* |
|---|---|
| Driver cancels 12+ hours before | Full refund |
| Driver cancels later | 50% refund |
| Owner cancels | Full refund plus a backup space if available |
| Space blocked on arrival | Backup space or full refund, plus credit |
| Overstay | 10-minute grace, then rising late fees |
| Owner payout | Weekly, after the dispute window closes |

## 7. Business model

KhaaliSpot takes a share of each booking, with no listing fee. Example for one parking day *(all figures are assumptions)*:

| | Share | Amount |
|---|---:|---:|
| **Driver pays** | 100% | **₹150** |
| Owner receives | 70% | ₹105 |
| Society receives | 10% | ₹15 |
| KhaaliSpot receives | 20% | ₹30 |
| Less payment costs, about 2% of the total | | −₹3 |
| **KhaaliSpot contribution** | | **₹27** |

- An owner with 22 booked days earns **₹2,310 a month**.
- KhaaliSpot makes about **₹594 per filled space per month**, before tax, insurance, support, refunds and marketing.
- Covering ₹3 lakh of monthly fixed costs needs about **505 filled spaces**.

Margins per space are thin, so density and low support costs matter more than total listings.

For reference, UK marketplace YourParkingSpace says it adds a [20% uplift to the owner's price](https://support.yourparkingspace.co.uk/hc/en-us/articles/211994145-Do-you-charge-commission) and deducts a 3% processing fee.

**Later revenue:** employer plans, society parking software and EV charging.

## 8. Competition

The idea is proven enough to have competitors. "Airbnb for parking" is therefore not a differentiator by itself.

| Player | What it shows |
|---|---|
| [ParkoBot](https://yourstory.com/2026/12/parkobot-rent-private-parking-spaces-robotic-barrier-app-kolkata) (Kolkata) | Closest match found: private spaces by the hour, using a robotic barrier |
| [ParkIT](https://peerlist.io/parkitbengaluru/project/parkit) (Bengaluru) | Peer-to-peer parking, starting in HSR Layout and Koramangala |
| [Park+](https://outlookbusiness.com/enterprise-3/big-idea-14/that-raw-nerve-in-personal-mobility-park-has-found-a-way-around-it-6256) | Established car-services brand that could move into this |
| JustPark, YourParkingSpace, SpotHero | Parking marketplaces operating abroad |

This comes from a brief web search. Try each Indian app as a customer before building.

**Where KhaaliSpot can win:**
1. **Society-first:** approval, controls and a revenue share are built in.
2. **Commuter passes:** recurring weekday use instead of one-off bookings.
3. **Return guarantee:** owners get their space back on time.
4. **No hardware:** launching a site takes a guard's phone, not a barrier.

## 9. Launch plan

Launch in **one neighbourhood**, not one city. Choose an area where homes sit within a 10-minute walk of offices or a metro station, street parking is painful and several societies are open to talking.

### Stage 0: Test without an app (weeks 1–4)
- Interview 20 owners, 20 drivers and 10 society committees.
- Use a form, WhatsApp, UPI and a spreadsheet to run bookings by hand.
- Get the legal opinion and an insurance quote.
- **Continue only if:** 15 spaces have written approval, 10 drivers **pay** for a month, and at least 2 societies agree.

### Stage 1: MVP pilot (timing depends on the app build)
- Finish the MVP, including the backend ([app plan](MOBILE_APP_PLAN.md), Phases 0–6), then pilot it in the same neighbourhood.
- **Continue only if:** 50 spaces are live, 60% of listed days are booked, 70% of drivers renew and under 2% of bookings overstay.

### Stage 2: Fill the neighbourhood (after the pilot)
- Reach 200 filled spaces, sign 2 employers and test hourly booking.

### Stage 3: Expand
- Repeat in nearby areas, then a second city.

All targets are assumptions. Recruit **drivers first** around one destination, then sign spaces near it, so that owners do not list and hear nothing.

## 10. Metrics

**North star:** completed parking days per week.

| Area | Metric |
|---|---|
| Supply | Approved spaces, days from sign-up to live |
| Marketplace | Share of listed days booked, searches with a suitable result |
| Trust | Overstays, blocked spaces and disputes per 100 bookings |
| Retention | Monthly pass renewals, owners active after 90 days |
| Money | Contribution per booking, cost to acquire a driver |

## 11. Technical outline

| Layer | Suggestion |
|---|---|
| Driver and owner app | Flutter, one codebase for Android and iOS |
| Guard, society and admin | Responsive web app |
| Backend | One Node.js (NestJS) application, not microservices |
| Database | PostgreSQL with PostGIS for location search |
| Payments | Provider supporting UPI, refunds and split payouts |
| Messages | Push, SMS and WhatsApp |
| Maps | Google Maps or an Indian provider, compared on cost |

**Core data:** `User`, `Vehicle`, `Site`, `Space`, `Approval`, `Availability`, `Booking`, `AccessEvent`, `Payment`, `Payout`, `Dispute`

**Requirements to get right early**
- Prevent double booking with a database constraint, not just an app check.
- Process payment notifications safely if they arrive twice.
- Show the exact bay only after booking.
- Collect minimal identity data, encrypt it and delete it on a schedule.
- Let guards check in vehicles when the network is down.

## 12. Legal and tax checklist

Confirm each with a lawyer or chartered accountant before launch:

- [ ] Right to rent: society bye-laws, leases and state rules
- [ ] Whether local rules treat this as commercial use of residential property
- [ ] Contract type: a limited licence to park, not a tenancy
- [ ] GST on the parking charge and platform fee
- [ ] Tax deduction and collection duties of an online marketplace
- [ ] Handling of customer money and payouts through a licensed payment provider
- [ ] Digital Personal Data Protection Act compliance
- [ ] Liability terms and insurance

## 13. Open questions

1. Will societies approve outside vehicles, and what share would they want?
2. How far will commuters walk to save money or time?
3. Is ₹2,000 or so a month enough for an owner to bother?
4. Will drivers renew, or arrange it privately after the first month?
5. Can insurance be bought at a cost the margin can bear?

## 14. Next steps

- [ ] Ask your own society and landlord whether your space can be rented out
- [ ] Pick one office cluster or metro station
- [ ] Interview 10 people who park there every day
- [ ] Try ParkoBot, ParkIT and Park+ as a customer
- [ ] Get one stranger to pay for one real space for one week
