import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getCalendarContext from '@salesforce/apex/CineSlateCalendarController.getCalendarContext';
import getCalendarData from '@salesforce/apex/CineSlateCalendarController.getCalendarData';

const WEEKDAY_LABELS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const MONTH_NAMES = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
];

const STATUS_STYLE_MAP = {
    Draft: { pillClass: 'event-pill status-draft', badgeClass: 'status-badge badge-draft' },
    Scheduled: { pillClass: 'event-pill status-scheduled', badgeClass: 'status-badge badge-scheduled' },
    'In Progress': { pillClass: 'event-pill status-in-progress', badgeClass: 'status-badge badge-in-progress' },
    Wrapped: { pillClass: 'event-pill status-wrapped', badgeClass: 'status-badge badge-wrapped' },
    Postponed: { pillClass: 'event-pill status-postponed', badgeClass: 'status-badge badge-postponed' },
    Cancelled: { pillClass: 'event-pill status-cancelled', badgeClass: 'status-badge badge-cancelled' }
};

export default class CineSlateShootCalendar extends NavigationMixin(LightningElement) {
    @track viewMode = 'month';
    @track focusDateIso = '';
    @track selectedProductionId = '';
    @track selectedCrewMemberId = '';
    @track selectedStatus = 'ALL';
    @track searchInput = '';
    @track debouncedSearch = '';
    @track selectedEvent = null;

    todayIso = '';
    timeZoneDisplayName = '';
    timeZoneId = '';
    contextData;
    calendarData;
    wiredContextResult;
    wiredDataResult;
    contextError;
    dataError;
    isLoading = true;
    searchTimer;

    connectedCallback() {
        const now = new Date();
        this.focusDateIso = this.formatDateParts(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate());
    }

    disconnectedCallback() {
        if (this.searchTimer) {
            clearTimeout(this.searchTimer);
        }
    }

    @wire(getCalendarContext)
    wiredContext(result) {
        this.wiredContextResult = result;
        if (result.data) {
            this.contextData = result.data;
            this.contextError = undefined;
            this.timeZoneId = result.data.timeZoneId || '';
            this.timeZoneDisplayName = result.data.timeZoneDisplayName || '';
            if (result.data.todayIso && !this.todayIso) {
                this.todayIso = result.data.todayIso;
                this.focusDateIso = result.data.todayIso;
            }
        } else if (result.error) {
            this.contextError = this.extractErrorMessage(result.error);
            this.isLoading = false;
        }
    }

    get visibleRange() {
        const anchor = this.parseIsoDate(this.focusDateIso || this.todayIso || '2026-12-24');
        if (this.viewMode === 'week') {
            const start = this.addDays(anchor, -anchor.getUTCDay());
            const end = this.addDays(start, 6);
            return {
                startDate: this.toIsoDate(start),
                endDate: this.toIsoDate(end)
            };
        }
        const monthFirst = new Date(Date.UTC(anchor.getUTCFullYear(), anchor.getUTCMonth(), 1));
        const monthLast = new Date(Date.UTC(anchor.getUTCFullYear(), anchor.getUTCMonth() + 1, 0));
        const gridStart = this.addDays(monthFirst, -monthFirst.getUTCDay());
        const gridEnd = this.addDays(monthLast, 6 - monthLast.getUTCDay());
        return {
            startDate: this.toIsoDate(gridStart),
            endDate: this.toIsoDate(gridEnd)
        };
    }

    get queryStartDate() {
        return this.visibleRange.startDate;
    }

    get queryEndDate() {
        return this.visibleRange.endDate;
    }

    get queryProductionId() {
        return this.selectedProductionId ? this.selectedProductionId : null;
    }

    get queryCrewMemberId() {
        return this.selectedCrewMemberId ? this.selectedCrewMemberId : null;
    }

    get queryStatus() {
        return this.selectedStatus && this.selectedStatus !== 'ALL' ? this.selectedStatus : 'ALL';
    }

    @wire(getCalendarData, {
        startDate: '$queryStartDate',
        endDate: '$queryEndDate',
        productionId: '$queryProductionId',
        crewMemberId: '$queryCrewMemberId',
        shootStatus: '$queryStatus',
        searchTerm: '$debouncedSearch'
    })
    wiredEvents(result) {
        this.wiredDataResult = result;
        if (result.data) {
            this.calendarData = result.data;
            this.dataError = undefined;
            this.isLoading = false;
            if (this.selectedEvent) {
                const updated = result.data.events.find((evt) => evt.id === this.selectedEvent.id);
                this.selectedEvent = updated ? this.decorateEvent(updated, false) : null;
            }
        } else if (result.error) {
            this.dataError = this.extractErrorMessage(result.error);
            this.isLoading = false;
        }
    }

    @api
    async refreshCalendar() {
        this.isLoading = true;
        try {
            const tasks = [];
            if (this.wiredContextResult) {
                tasks.push(refreshApex(this.wiredContextResult));
            }
            if (this.wiredDataResult) {
                tasks.push(refreshApex(this.wiredDataResult));
            }
            await Promise.all(tasks);
        } catch (err) {
            this.dataError = this.extractErrorMessage(err);
        } finally {
            this.isLoading = false;
        }
    }

    get errorMessage() {
        return this.dataError || this.contextError || '';
    }

    get hasError() {
        return Boolean(this.errorMessage);
    }

    get isMonthView() {
        return this.viewMode === 'month';
    }

    get isWeekView() {
        return this.viewMode === 'week';
    }

    get monthButtonVariant() {
        return this.isMonthView ? 'brand' : 'neutral';
    }

    get weekButtonVariant() {
        return this.isWeekView ? 'brand' : 'neutral';
    }

    get periodTitle() {
        const anchor = this.parseIsoDate(this.focusDateIso || this.todayIso || '2026-12-24');
        if (this.isWeekView) {
            const { startDate, endDate } = this.visibleRange;
            const start = this.parseIsoDate(startDate);
            const end = this.parseIsoDate(endDate);
            const startLabel = `${MONTH_NAMES[start.getUTCMonth()].slice(0, 3)} ${start.getUTCDate()}`;
            const endLabel = `${MONTH_NAMES[end.getUTCMonth()].slice(0, 3)} ${end.getUTCDate()}, ${end.getUTCFullYear()}`;
            return `Week of ${startLabel} - ${endLabel}`;
        }
        return `${MONTH_NAMES[anchor.getUTCMonth()]} ${anchor.getUTCFullYear()}`;
    }

    get weekdayHeaders() {
        return WEEKDAY_LABELS.map((label) => ({ key: label, label }));
    }

    get productionOptions() {
        const options = [{ label: 'All Productions', value: '' }];
        if (this.contextData?.productions) {
            this.contextData.productions.forEach((item) => {
                options.push({ label: item.label, value: item.value });
            });
        }
        return options;
    }

    get crewOptions() {
        const options = [{ label: 'All Crew Members', value: '' }];
        if (this.contextData?.crewMembers) {
            this.contextData.crewMembers.forEach((item) => {
                options.push({
                    label: item.secondaryLabel ? `${item.label} (${item.secondaryLabel})` : item.label,
                    value: item.value
                });
            });
        }
        return options;
    }

    get statusOptions() {
        const options = [{ label: 'All Statuses', value: 'ALL' }];
        if (this.contextData?.shootStatuses) {
            this.contextData.shootStatuses.forEach((item) => {
                options.push({ label: item.label, value: item.value });
            });
        }
        return options;
    }

    get hasActiveFilters() {
        return Boolean(
            this.selectedProductionId ||
                this.selectedCrewMemberId ||
                (this.selectedStatus && this.selectedStatus !== 'ALL') ||
                this.debouncedSearch
        );
    }

    get summaryStats() {
        return {
            totalEvents: this.calendarData?.totalEvents ?? 0,
            overnightCount: this.calendarData?.overnightCount ?? 0,
            totalAssignments: this.calendarData?.totalAssignments ?? 0,
            distinctCrewCount: this.calendarData?.distinctCrewCount ?? 0
        };
    }

    get hasEvents() {
        return (this.calendarData?.events?.length || 0) > 0;
    }

    get showEmptyBanner() {
        return !this.isLoading && !this.hasError && !this.hasEvents;
    }

    get calendarDays() {
        const { startDate, endDate } = this.visibleRange;
        const start = this.parseIsoDate(startDate);
        const end = this.parseIsoDate(endDate);
        const anchor = this.parseIsoDate(this.focusDateIso || this.todayIso || '2026-12-24');
        const activeMonth = anchor.getUTCMonth();

        const eventsByDay = new Map();
        const rawEvents = this.calendarData?.events || [];

        rawEvents.forEach((evt) => {
            const evtStartKey = evt.startDateKey || evt.shootDateIso;
            const evtEndKey = evt.endDateKey || evtStartKey;
            if (!evtStartKey) {
                return;
            }
            const cur = this.parseIsoDate(evtStartKey);
            const last = this.parseIsoDate(evtEndKey);
            let safety = 0;
            while (cur <= last && safety < 14) {
                const key = this.toIsoDate(cur);
                if (key >= startDate && key <= endDate) {
                    if (!eventsByDay.has(key)) {
                        eventsByDay.set(key, []);
                    }
                    const isContinuation = evt.isOvernight && key !== evtStartKey;
                    eventsByDay.get(key).push(this.decorateEvent(evt, isContinuation));
                }
                cur.setUTCDate(cur.getUTCDate() + 1);
                safety += 1;
            }
        });

        const cells = [];
        const iter = new Date(start.getTime());
        while (iter <= end) {
            const iso = this.toIsoDate(iter);
            const isOutsideMonth = this.isMonthView && iter.getUTCMonth() !== activeMonth;
            const isToday = iso === this.todayIso;
            const dayEvents = eventsByDay.get(iso) || [];
            const dayClasses = ['calendar-cell'];
            if (isOutsideMonth) {
                dayClasses.push('cell-outside');
            }
            if (isToday) {
                dayClasses.push('cell-today');
            }
            if (dayEvents.length > 0) {
                dayClasses.push('cell-has-events');
            }

            cells.push({
                dateIso: iso,
                dayNumber: iter.getUTCDate(),
                weekdayShort: WEEKDAY_LABELS[iter.getUTCDay()],
                isToday,
                isOutsideMonth,
                cellClass: dayClasses.join(' '),
                events: dayEvents,
                hasEvents: dayEvents.length > 0
            });
            iter.setUTCDate(iter.getUTCDate() + 1);
        }
        return cells;
    }

    get gridClass() {
        return this.isWeekView ? 'calendar-grid week-grid' : 'calendar-grid month-grid';
    }

    get selectedEventAssignments() {
        return this.selectedEvent?.assignments || [];
    }

    get hasSelectedAssignments() {
        return this.selectedEventAssignments.length > 0;
    }

    decorateEvent(evt, isContinuation) {
        const styleInfo = STATUS_STYLE_MAP[evt.status] || STATUS_STYLE_MAP.Draft;
        const assignments = (evt.assignments || []).map((asn) => ({
            ...asn,
            rowClass: asn.isCancelledOrNoShow ? 'crew-row crew-row-inactive' : 'crew-row'
        }));
        const cardKey = `${evt.id}-${isContinuation ? 'cont' : 'start'}`;
        return {
            ...evt,
            cardKey,
            isContinuation,
            pillClass: `${styleInfo.pillClass}${isContinuation ? ' event-continuation' : ''}`,
            badgeClass: styleInfo.badgeClass,
            crewLabel: `${evt.activeCrewCount ?? 0} crew`,
            unitLabel: evt.unitType || 'Main Unit',
            displayTime: isContinuation ? `Cont. ends ${evt.endTimeLabel}` : evt.timeWindowLabel,
            assignments
        };
    }

    handleViewMonth() {
        if (this.viewMode !== 'month') {
            this.isLoading = true;
            this.viewMode = 'month';
        }
    }

    handleViewWeek() {
        if (this.viewMode !== 'week') {
            this.isLoading = true;
            this.viewMode = 'week';
        }
    }

    handlePrev() {
        this.shiftPeriod(-1);
    }

    handleNext() {
        this.shiftPeriod(1);
    }

    handleToday() {
        const target = this.todayIso || this.toIsoDate(new Date());
        if (this.focusDateIso !== target) {
            this.isLoading = true;
            this.focusDateIso = target;
        }
    }

    handleDateJump(event) {
        const picked = event.detail.value;
        if (picked && picked !== this.focusDateIso) {
            this.isLoading = true;
            this.focusDateIso = picked;
        }
    }

    handleProductionChange(event) {
        this.isLoading = true;
        this.selectedProductionId = event.detail.value;
    }

    handleCrewChange(event) {
        this.isLoading = true;
        this.selectedCrewMemberId = event.detail.value;
    }

    handleStatusChange(event) {
        this.isLoading = true;
        this.selectedStatus = event.detail.value;
    }

    handleSearchChange(event) {
        const value = event.detail.value || '';
        this.searchInput = value;
        if (this.searchTimer) {
            clearTimeout(this.searchTimer);
        }
        // Debounce Apex re-wire while typing to avoid excessive server round-trips.
        this.searchTimer = setTimeout(() => {
            const trimmed = value.trim();
            if (trimmed !== this.debouncedSearch) {
                this.isLoading = true;
                this.debouncedSearch = trimmed;
            }
        }, 300);
    }

    handleClearFilters() {
        this.isLoading = true;
        this.selectedProductionId = '';
        this.selectedCrewMemberId = '';
        this.selectedStatus = 'ALL';
        this.searchInput = '';
        this.debouncedSearch = '';
        this.selectedEvent = null;
    }

    handleRefresh() {
        this.refreshCalendar();
    }

    handleSelectEvent(event) {
        const eventId = event.currentTarget.dataset.id;
        this.openEventById(eventId);
    }

    handleEventKeyDown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.openEventById(event.currentTarget.dataset.id);
        }
    }

    openEventById(eventId) {
        const found = (this.calendarData?.events || []).find((item) => item.id === eventId);
        if (found) {
            this.selectedEvent = this.decorateEvent(found, false);
        }
    }

    handleCloseModal() {
        this.selectedEvent = null;
    }

    handleModalContainerClick(event) {
        event.stopPropagation();
    }

    handleNavigateRecord(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.recordId;
        const objectApiName = event.currentTarget.dataset.objectApi;
        if (!recordId) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName,
                actionName: 'view'
            }
        });
    }

    shiftPeriod(direction) {
        const anchor = this.parseIsoDate(this.focusDateIso || this.todayIso || '2026-12-24');
        this.isLoading = true;
        if (this.isWeekView) {
            this.focusDateIso = this.toIsoDate(this.addDays(anchor, direction * 7));
        } else {
            const targetMonth = new Date(
                Date.UTC(anchor.getUTCFullYear(), anchor.getUTCMonth() + direction, 1)
            );
            this.focusDateIso = this.toIsoDate(targetMonth);
        }
    }

    parseIsoDate(iso) {
        const parts = (iso || '2026-12-24').split('-').map((n) => parseInt(n, 10));
        return new Date(Date.UTC(parts[0], parts[1] - 1, parts[2]));
    }

    addDays(dateObj, delta) {
        const copy = new Date(dateObj.getTime());
        copy.setUTCDate(copy.getUTCDate() + delta);
        return copy;
    }

    toIsoDate(dateObj) {
        return this.formatDateParts(
            dateObj.getUTCFullYear(),
            dateObj.getUTCMonth(),
            dateObj.getUTCDate()
        );
    }

    formatDateParts(year, zeroMonth, day) {
        const mm = String(zeroMonth + 1).padStart(2, '0');
        const dd = String(day).padStart(2, '0');
        return `${year}-${mm}-${dd}`;
    }

    extractErrorMessage(error) {
        if (!error) {
            return 'Unexpected error communicating with Salesforce.';
        }
        if (Array.isArray(error.body)) {
            return error.body.map((e) => e.message).join('; ');
        }
        if (error.body && typeof error.body.message === 'string') {
            return error.body.message;
        }
        if (typeof error.message === 'string') {
            return error.message;
        }
        return 'Unable to load shoot calendar.';
    }
}
