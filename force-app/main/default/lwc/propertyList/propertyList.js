import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import PROPERTY_OBJECT from '@salesforce/schema/Property__c';
import CURRENCY from '@salesforce/i18n/currency';

import getNearbyProperties
    from '@salesforce/apex/PropertyListController.getNearbyProperties';

const PAGE_SIZE = 25;

const COLUMNS = [
    {
        label: 'Property Name',
        type: 'button',
        typeAttributes: {
            label: { fieldName: 'Name' },
            name: 'view',
            variant: 'base'
        }
    },
    {
        label: 'City',
        fieldName: 'City__c'
    },
    {
        label: 'State',
        fieldName: 'State__c'
    },
    {
        label: 'Property Type',
        fieldName: 'Type__c'
    },
    {
        label: 'Rent',
        fieldName: 'Rent__c',
        type: 'currency',
        typeAttributes: {
            currencyCode: CURRENCY
        }
    },
    {
        label: 'Availability',
        fieldName: 'Status__c'
    },
    {
        label: 'Furnishing Status',
        fieldName: 'Furnishing_Status__c'
    }
];

export default class PropertyList extends NavigationMixin(
    LightningElement
) {

    columns = COLUMNS;
    properties = [];
    cursors = [null];

    isLoading = false;
    isLocating = false;
    hasNext = false;
    showCreate = false;

    error;
    locationError;

    minRent = '';
    maxRent = '';
    availability = '';
    furnishing = '';
    distanceKm = '';

    userLatitude = null;
    userLongitude = null;

    appliedFilters = {
        minRent: null,
        maxRent: null,
        availability: null,
        furnishing: null,
        userLatitude: null,
        userLongitude: null,
        distanceKm: null
    };

    @wire(getObjectInfo, {
        objectApiName: PROPERTY_OBJECT
    })
    propertyObjectInfo;

    get canCreateProperty() {
        return this.propertyObjectInfo?.data?.createable === true;
    }

    get availabilityOptions() {

        return [
            { label: 'All', value: '' },
            { label: 'Available', value: 'Available' },
            { label: 'Occupied', value: 'Occupied' }
        ];
    }

    get furnishingOptions() {

        return [
            { label: 'All', value: '' },
            { label: 'Furnished', value: 'Furnished' },
            {
                label: 'Semi-Furnished',
                value: 'Semi-Furnished'
            },
            {
                label: 'Unfurnished',
                value: 'Unfurnished'
            }
        ];
    }

    get isBusy() {
        return this.isLoading || this.isLocating;
    }

    get hasLocation() {

        return this.userLatitude !== null &&
            this.userLongitude !== null;
    }

    get hasProperties() {
        return this.properties.length > 0;
    }

    get pageNumber() {
        return this.cursors.length;
    }

    get recordCount() {
        return this.properties.length;
    }

    get isPreviousDisabled() {

        return this.cursors.length <= 1 ||
            this.isBusy;
    }

    get isNextDisabled() {

        return !this.hasNext || this.isBusy;
    }

    connectedCallback() {

        this.loadProperties([null]);
    }

    handleFilterChange(event) {

        const name = event.target.name;

        this[name] = event.detail?.value ??
            event.target.value;
    }

    async handleUseLocation() {

        if (this.isBusy) {
            return;
        }

        this.locationError = undefined;
        this.userLatitude = null;
        this.userLongitude = null;

        if (!navigator.geolocation) {

            this.locationError =
                'Geolocation is not supported by your browser.';

            return;
        }

        this.isLocating = true;

        try {

            const position = await new Promise(
                (resolve, reject) => {

                    navigator.geolocation.getCurrentPosition(
                        resolve,
                        reject,
                        {
                            enableHighAccuracy: true,
                            timeout: 20000,
                            maximumAge: 0
                        }
                    );
                }
            );

            const latitude = position.coords.latitude;
            const longitude = position.coords.longitude;

            if (!Number.isFinite(latitude) ||
                !Number.isFinite(longitude)) {

                throw new Error('Invalid location coordinates.');
            }

            this.userLatitude = latitude;
            this.userLongitude = longitude;

        } catch (error) {

            this.userLatitude = null;
            this.userLongitude = null;

            switch (error.code) {

                case 1:

                    this.locationError =
                        'Location permission denied. ' +
                        'Please allow location access in your browser.';

                    break;

                case 2:

                    this.locationError =
                        'Your current location is unavailable.';

                    break;

                case 3:

                    this.locationError =
                        'Location request timed out. Please try again.';

                    break;

                default:

                    this.locationError =
                        'Unable to retrieve your current location.';
            }

        } finally {

            this.isLocating = false;
        }
    }

    handleApplyFilters() {

        if (this.isBusy) {
            return;
        }

        this.error = undefined;

        const inputs =
            this.template.querySelectorAll('lightning-input');

        let isValid = true;

        inputs.forEach(input => {

            input.reportValidity();

            if (!input.checkValidity()) {
                isValid = false;
            }
        });

        if (!isValid) {
            return;
        }

        const minRent = this.minRent === ''
            ? null : Number(this.minRent);

        const maxRent = this.maxRent === ''
            ? null : Number(this.maxRent);

        const distanceKm = this.distanceKm === ''
            ? null : Number(this.distanceKm);

        if (minRent !== null &&
            maxRent !== null &&
            minRent > maxRent) {

            this.error =
                'Minimum rent cannot exceed maximum rent.';

            return;
        }

        if (distanceKm !== null &&
            (!Number.isFinite(distanceKm) || distanceKm <= 0)) {

            this.error =
                'Distance must be greater than zero.';

            return;
        }

        if (distanceKm !== null && !this.hasLocation) {

            this.error =
                'Click Use My Location before applying the distance filter.';

            return;
        }

        const filters = {

            minRent: minRent,

            maxRent: maxRent,

            availability: this.availability || null,

            furnishing: this.furnishing || null,

            distanceKm: distanceKm,

            userLatitude: distanceKm !== null
                ? this.userLatitude
                : null,

            userLongitude: distanceKm !== null
                ? this.userLongitude
                : null
        };

        this.loadProperties([null], filters);
    }

    handleResetFilters() {

        if (this.isBusy) {
            return;
        }

        this.minRent = '';
        this.maxRent = '';
        this.availability = '';
        this.furnishing = '';
        this.distanceKm = '';

        this.userLatitude = null;
        this.userLongitude = null;

        this.error = undefined;
        this.locationError = undefined;

        const filters = {

            minRent: null,
            maxRent: null,
            availability: null,
            furnishing: null,
            userLatitude: null,
            userLongitude: null,
            distanceKm: null
        };

        this.loadProperties([null], filters);
    }

    async loadProperties(
        cursors,
        filters = this.appliedFilters
    ) {

        if (this.isBusy) {
            return;
        }

        this.isLoading = true;
        this.error = undefined;

        try {

            const lastRecordId =
                cursors[cursors.length - 1];

            const result = await getNearbyProperties({

                lastRecordId: lastRecordId,

                minRent: filters.minRent,

                maxRent: filters.maxRent,

                availability: filters.availability,

                furnishing: filters.furnishing,

                userLatitude: filters.userLatitude,

                userLongitude: filters.userLongitude,

                distanceKm: filters.distanceKm
            });

            this.hasNext = result.length > PAGE_SIZE;

            this.properties = result.slice(0, PAGE_SIZE);

            this.cursors = [...cursors];

            this.appliedFilters = { ...filters };

        } catch (error) {

            this.error =
                error?.body?.message ||
                error?.message ||
                'Unable to retrieve properties.';

        } finally {

            this.isLoading = false;
        }
    }

    handleNext() {

        if (this.isNextDisabled ||
            !this.properties.length) {

            return;
        }

        const lastRecordId =
            this.properties[this.properties.length - 1].Id;

        this.loadProperties([
            ...this.cursors,
            lastRecordId
        ]);
    }

    handlePrevious() {

        if (this.isPreviousDisabled) {
            return;
        }

        this.loadProperties(
            this.cursors.slice(0, -1)
        );
    }

    handleRowAction(event) {

        if (event.detail.action.name === 'view') {

            this[NavigationMixin.Navigate]({

                type: 'standard__recordPage',

                attributes: {

                    recordId: event.detail.row.Id,

                    objectApiName: 'Property__c',

                    actionName: 'view'
                }
            });
        }
    }

    handleNewProperty() {

        this.showCreate = true;
        this.error = undefined;
    }

    handleCreateCancel() {

        this.showCreate = false;
    }

    handlePropertySaved() {

        this.showCreate = false;

        this.handleResetFilters();
    }
}