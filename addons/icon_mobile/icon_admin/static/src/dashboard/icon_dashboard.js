/**
 * iCON Store administration dashboard.
 *
 * Every figure comes from one call to icon.admin.dashboard.get_dashboard_data,
 * which aggregates in PostgreSQL through the ORM. Nothing is computed in the
 * browser from a list of records, so the dashboard costs the same whether the
 * database holds a hundred sell requests or a million.
 *
 * Every card and every pending-action row navigates to the matching filtered
 * Odoo view through the action service, so the list that opens is the real one:
 * searchable, groupable, exportable, with its own breadcrumbs and a working
 * browser back button.
 *
 * Charts use Chart.js from Odoo's own web.chartjs_lib bundle -- the same
 * library the standard graph view loads -- rather than a second charting
 * dependency.
 */
import {
    Component,
    onMounted,
    onWillStart,
    onWillUnmount,
    useRef,
    useState,
} from "@odoo/owl";
import { loadBundle } from "@web/core/assets";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardActionServiceProps } from "@web/webclient/actions/action_service";
import { _t } from "@web/core/l10n/translation";

/**
 * Date ranges offered by the filter bar. Each returns {from, to} as
 * YYYY-MM-DD, computed in the browser's local time, which is the timezone the
 * person reading the dashboard is in; the server then converts to UTC using
 * the user's configured timezone.
 */
function isoDate(date) {
    const pad = (n) => String(n).padStart(2, "0");
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

function shiftDays(days) {
    const d = new Date();
    d.setDate(d.getDate() + days);
    return d;
}

export const DATE_RANGES = [
    { key: "all", label: _t("All time"), range: () => ({ from: null, to: null }) },
    {
        key: "today",
        label: _t("Today"),
        range: () => ({ from: isoDate(new Date()), to: isoDate(new Date()) }),
    },
    {
        key: "yesterday",
        label: _t("Yesterday"),
        range: () => ({ from: isoDate(shiftDays(-1)), to: isoDate(shiftDays(-1)) }),
    },
    {
        key: "last7",
        label: _t("Last 7 days"),
        range: () => ({ from: isoDate(shiftDays(-6)), to: isoDate(new Date()) }),
    },
    {
        key: "this_month",
        label: _t("This month"),
        range: () => {
            const now = new Date();
            return {
                from: isoDate(new Date(now.getFullYear(), now.getMonth(), 1)),
                to: isoDate(now),
            };
        },
    },
    {
        key: "last_month",
        label: _t("Last month"),
        range: () => {
            const now = new Date();
            return {
                from: isoDate(new Date(now.getFullYear(), now.getMonth() - 1, 1)),
                to: isoDate(new Date(now.getFullYear(), now.getMonth(), 0)),
            };
        },
    },
    { key: "custom", label: _t("Custom range"), range: null },
];

/** Chart colours, taken from the SCSS tokens so the two never drift apart. */
const CHART_COLORS = [
    "#2E7D53", "#2563EB", "#B45309", "#15803D",
    "#7C3AED", "#0E7490", "#BE185D", "#4D7C0F",
];

export class IconAdminDashboard extends Component {
    static template = "icon_admin.Dashboard";
    static props = { ...standardActionServiceProps };

    setup() {
        this.orm = useService("orm");
        this.action = useService("action");
        this.notification = useService("notification");

        this.ranges = DATE_RANGES;
        this.activityRef = useRef("activityChart");
        this.buybackRef = useRef("buybackChart");
        this.repairRef = useRef("repairChart");
        this.orderRef = useRef("orderChart");
        this.brandRef = useRef("brandChart");
        this.charts = [];

        this.state = useState({
            loading: true,
            /** Set when the server call fails, so the user sees why. */
            error: null,
            data: null,
            rangeKey: "all",
            customFrom: "",
            customTo: "",
            storeId: null,
        });

        onWillStart(async () => {
            // Chart.js and the figures load together rather than one after the
            // other, so the dashboard appears in one step.
            const [, data] = await Promise.all([
                loadBundle("web.chartjs_lib"),
                this.fetch(),
            ]);
            this.state.data = data;
            this.state.loading = false;
        });

        onMounted(() => this.drawCharts());
        onWillUnmount(() => this.destroyCharts());
    }

    // ------------------------------------------------------------------
    // data
    // ------------------------------------------------------------------
    get period() {
        if (this.state.rangeKey === "custom") {
            return { from: this.state.customFrom || null, to: this.state.customTo || null };
        }
        const range = this.ranges.find((r) => r.key === this.state.rangeKey);
        return range && range.range ? range.range() : { from: null, to: null };
    }

    async fetch() {
        const { from, to } = this.period;
        try {
            const data = await this.orm.call("icon.admin.dashboard", "get_dashboard_data", [], {
                date_from: from,
                date_to: to,
                store_id: this.state.storeId || null,
            });
            this.state.error = null;
            return data;
        } catch (error) {
            // An access error or a server problem must not leave a dashboard of
            // stale numbers on screen pretending to be current.
            this.state.error =
                (error && error.data && error.data.message) ||
                (error && error.message) ||
                _t("The dashboard figures could not be loaded.");
            return null;
        }
    }

    async reload() {
        this.state.loading = true;
        this.destroyCharts();
        const data = await this.fetch();
        if (data) {
            this.state.data = data;
        }
        this.state.loading = false;
        // The canvases are replaced when the template re-renders, so the charts
        // are redrawn on the next tick rather than against detached nodes.
        await Promise.resolve();
        this.drawCharts();
    }

    onRangeChange(key) {
        this.state.rangeKey = key;
        if (key !== "custom") {
            this.reload();
        }
    }

    onCustomDateChange() {
        if (this.state.customFrom && this.state.customTo) {
            if (this.state.customFrom > this.state.customTo) {
                this.notification.add(_t('"From" must be before "To".'), { type: "warning" });
                return;
            }
            this.reload();
        }
    }

    onStoreChange(value) {
        this.state.storeId = value ? parseInt(value, 10) : null;
        this.reload();
    }

    // ------------------------------------------------------------------
    // navigation
    // ------------------------------------------------------------------
    /**
     * Open the Odoo view behind a card.
     *
     * The action is loaded first, then the card's domain is ANDed onto the
     * action's own domain and the result is opened. Loading rather than
     * hand-building the action is what keeps the view, the search view, the
     * context and the no-content help exactly as the menu entry would give
     * them, so the list that opens is the same screen reached from the sidebar
     * -- only narrower.
     *
     * @param {Object} entry a card, money tile or pending-action row
     * @param {Object} [options]
     * @param {boolean} [options.withPeriod=true] also apply the dashboard's
     *   date filter. Pending actions pass false: a pickup nobody was assigned
     *   to last month still needs an agent today, so hiding it behind "this
     *   month" would defeat the point of the list.
     */
    async openCard(entry, { withPeriod = true } = {}) {
        if (!entry || !entry.action) {
            return;
        }
        const extra = [...(entry.domain || [])];
        const { from, to } = this.period;
        if (withPeriod && (from || to)) {
            const field = entry.date_field || "create_date";
            if (from) {
                extra.push([field, ">=", `${from} 00:00:00`]);
            }
            if (to) {
                extra.push([field, "<=", `${to} 23:59:59`]);
            }
        }
        try {
            const action = await this.action.loadAction(entry.action);
            // Every action a dashboard card points at is defined in
            // views/*.xml with a literal domain, so this is an array or
            // nothing. A string domain would be a dynamic expression that
            // cannot be concatenated with ours; rather than silently show a
            // list that does not match the number clicked, the card opens
            // unfiltered and says so.
            if (action.domain && !Array.isArray(action.domain)) {
                this.notification.add(
                    _t("Opening the full list: this screen filters itself and cannot be narrowed further."),
                    { type: "info" }
                );
                await this.action.doAction(action, { onClose: () => this.reload() });
                return;
            }
            const domain = [...(action.domain || []), ...extra];
            await this.action.doAction(
                { ...action, domain },
                {
                    // Reload on the way back, so a request they just assigned
                    // disappears from "Pickups with no agent".
                    onClose: () => this.reload(),
                }
            );
        } catch {
            this.notification.add(_t("That screen could not be opened."), { type: "danger" });
        }
    }

    // ------------------------------------------------------------------
    // formatting
    // ------------------------------------------------------------------
    get currency() {
        return (this.state.data && this.state.data.currency) || { symbol: "", position: "before", decimal_places: 2 };
    }

    formatMoney(amount) {
        const currency = this.currency;
        const value = Number(amount || 0).toLocaleString(undefined, {
            minimumFractionDigits: 0,
            maximumFractionDigits: 0,
        });
        return currency.position === "after"
            ? `${value} ${currency.symbol}`
            : `${currency.symbol}${value}`;
    }

    formatNumber(value) {
        return Number(value || 0).toLocaleString();
    }

    get periodLabel() {
        const range = this.ranges.find((r) => r.key === this.state.rangeKey);
        if (this.state.rangeKey === "custom") {
            const { from, to } = this.period;
            return from && to ? `${from} to ${to}` : _t("Pick a date range");
        }
        return range ? range.label : "";
    }

    /**
     * The comparison caption, e.g. "vs the previous 7 days".
     *
     * Empty while the range is "All time": there is no previous all time, so
     * the tiles show a figure and no arrow rather than an arrow that means
     * nothing.
     */
    get comparisonLabel() {
        const comparison = this.state.data && this.state.data.comparison;
        return comparison ? _t("vs %s", comparison.label) : "";
    }

    /** The arrow and percentage printed on a money tile, or "" for none. */
    deltaText(tile) {
        if (tile.from_zero) {
            return _t("new");
        }
        if (typeof tile.delta_pct !== "number") {
            return "";
        }
        if (tile.delta_pct === 0) {
            return _t("no change");
        }
        const arrow = tile.delta_pct > 0 ? "\u2191" : "\u2193";
        return `${arrow} ${Math.abs(tile.delta_pct).toLocaleString()}%`;
    }

    /**
     * Good news, bad news or neither.
     *
     * The sign alone cannot decide: revenue rising is good, the unpaid balance
     * rising is not, and paying more out for devices is simply more trading.
     * The server says which way is up for each tile.
     */
    deltaTone(tile) {
        if (tile.from_zero) {
            return tile.direction === "up_bad" ? "bad" : "good";
        }
        if (typeof tile.delta_pct !== "number" || tile.delta_pct === 0) {
            return "flat";
        }
        if (tile.direction === "neutral" || !tile.direction) {
            return "flat";
        }
        const rising = tile.delta_pct > 0;
        const risingIsGood = tile.direction === "up_good";
        return rising === risingIsGood ? "good" : "bad";
    }

    /** A full sentence for the tile's tooltip, so the badge is never cryptic. */
    deltaTitle(tile) {
        const comparison = this.state.data && this.state.data.comparison;
        if (!comparison || typeof tile.previous !== "number") {
            return tile.hint || "";
        }
        return _t(
            "%(label)s was %(amount)s in %(period)s (%(from)s to %(to)s).",
            {
                label: tile.label,
                amount: this.formatMoney(tile.previous),
                period: comparison.label,
                from: comparison.date_from,
                to: comparison.date_to,
            }
        );
    }

    // ------------------------------------------------------------------
    // needs attention
    // ------------------------------------------------------------------
    /** How many records, in total, are waiting for somebody. */
    get pendingTotal() {
        const pending = (this.state.data && this.state.data.pending) || [];
        return pending.reduce((total, item) => total + (item.value || 0), 0);
    }

    /** How many of those are in the "Do this first" band. */
    get pendingUrgentTotal() {
        const pending = (this.state.data && this.state.data.pending) || [];
        return pending
            .filter((item) => item.severity === "urgent")
            .reduce((total, item) => total + (item.value || 0), 0);
    }

    /** One line summarising the queue, written for someone starting their day. */
    get pendingSummary() {
        const total = this.pendingTotal;
        if (!total) {
            return "";
        }
        const urgent = this.pendingUrgentTotal;
        const items = _t("%s records are waiting", this.formatNumber(total));
        return urgent
            ? `${items} \u00b7 ${_t("%s need doing first", this.formatNumber(urgent))}`
            : items;
    }

    get groupList() {
        const groups = (this.state.data && this.state.data.groups) || {};
        return Object.keys(groups).map((key) => ({ key, ...groups[key] }));
    }

    // ------------------------------------------------------------------
    // charts
    // ------------------------------------------------------------------
    destroyCharts() {
        for (const chart of this.charts) {
            try {
                chart.destroy();
            } catch {
                // A chart whose canvas is already gone cannot be destroyed, and
                // it does not need to be.
            }
        }
        this.charts = [];
    }

    drawCharts() {
        const data = this.state.data;
        if (!data || typeof Chart === "undefined") {
            return;
        }
        this.destroyCharts();
        const charts = data.charts || {};
        this.drawActivity(charts.activity);
        this.drawDonut(this.buybackRef, charts.buyback_states);
        this.drawDonut(this.repairRef, charts.repair_states);
        this.drawDonut(this.orderRef, charts.order_states);
        this.drawBar(this.brandRef, charts.top_brands);
    }

    drawActivity(activity) {
        const canvas = this.activityRef.el;
        if (!canvas || !activity || !activity.labels.length) {
            return;
        }
        // Dates are shown short; the full date stays in the tooltip.
        const labels = activity.labels.map((label) => {
            const d = new Date(`${label}T00:00:00`);
            return activity.granularity === "day"
                ? d.toLocaleDateString(undefined, { day: "numeric", month: "short" })
                : d.toLocaleDateString(undefined, { month: "short", year: "2-digit" });
        });
        this.charts.push(
            new Chart(canvas, {
                type: "line",
                data: {
                    labels,
                    datasets: activity.series.map((series, index) => ({
                        label: series.label,
                        data: series.values,
                        borderColor: CHART_COLORS[index % CHART_COLORS.length],
                        backgroundColor: `${CHART_COLORS[index % CHART_COLORS.length]}1A`,
                        borderWidth: 2,
                        pointRadius: activity.labels.length > 40 ? 0 : 2,
                        tension: 0.3,
                        fill: true,
                    })),
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    interaction: { mode: "index", intersect: false },
                    plugins: {
                        legend: { position: "bottom", labels: { boxWidth: 12, usePointStyle: true } },
                    },
                    scales: {
                        y: { beginAtZero: true, ticks: { precision: 0 }, grid: { color: "#EFEDEA" } },
                        x: { grid: { display: false } },
                    },
                },
            })
        );
    }

    drawDonut(ref, chart) {
        const canvas = ref.el;
        if (!canvas || !chart || !chart.slices.length) {
            return;
        }
        this.charts.push(
            new Chart(canvas, {
                type: "doughnut",
                data: {
                    labels: chart.slices.map((slice) => slice.label),
                    datasets: [
                        {
                            data: chart.slices.map((slice) => slice.value),
                            backgroundColor: chart.slices.map(
                                (_slice, index) => CHART_COLORS[index % CHART_COLORS.length]
                            ),
                            borderWidth: 0,
                        },
                    ],
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    cutout: "62%",
                    plugins: {
                        legend: { position: "bottom", labels: { boxWidth: 10, usePointStyle: true } },
                    },
                },
            })
        );
    }

    drawBar(ref, chart) {
        const canvas = ref.el;
        if (!canvas || !chart || !chart.slices.length) {
            return;
        }
        this.charts.push(
            new Chart(canvas, {
                type: "bar",
                data: {
                    labels: chart.slices.map((slice) => slice.label),
                    datasets: [
                        {
                            data: chart.slices.map((slice) => slice.value),
                            backgroundColor: CHART_COLORS[0],
                            borderRadius: 4,
                            maxBarThickness: 28,
                        },
                    ],
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    indexAxis: "y",
                    plugins: { legend: { display: false } },
                    scales: {
                        x: { beginAtZero: true, ticks: { precision: 0 }, grid: { color: "#EFEDEA" } },
                        y: { grid: { display: false } },
                    },
                },
            })
        );
    }
}

registry.category("actions").add("icon_admin_dashboard", IconAdminDashboard);
