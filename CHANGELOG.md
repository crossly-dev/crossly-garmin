# Changelog

All notable changes to Crossly for Garmin. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - not released yet

First version. Not published to the Connect IQ Store, and not yet run on a real watch.

### Added

- Today: revenue for the last 30 days, orders to ship and unread messages.
- Orders: the most recent orders waiting to ship, with title or SKU, price, marketplace and buyer.
- Order detail: item, price, marketplace, buyer, ship to, quantity, order number, status, sold and ship by.
- Not connected: how to paste a Crossly token, and a clear message when a token is rejected.
- A glance with the three Today numbers, refreshed in the background about every 30 minutes.
- Settings in the Connect IQ phone app: Crossly token, currency symbol, API address.
- A missing token scope shows `--` for that number. A response that is too large for the watch is asked again
  with fewer orders.
- Support for 73 watches with Connect IQ 5 or newer.
