import { LightningElement, api, wire } from 'lwc';

import {
    getRecord,
    getFieldValue,
    notifyRecordUpdateAvailable
} from 'lightning/uiRecordApi';

import { getObjectInfo } from 'lightning/uiObjectInfoApi';

import PROPERTY_OBJECT from
    '@salesforce/schema/Property__c';

import geocodeProperty from
    '@salesforce/apex/PropertyGeocodingService.geocodeProperty';

import { ShowToastEvent } from
    'lightning/platformShowToastEvent';

const NAME_FIELD = 'Property__c.Name';

const LATITUDE_FIELD =
    'Property__c.Location__Latitude__s';

const LONGITUDE_FIELD =
    'Property__c.Location__Longitude__s';

const FIELDS = [
    NAME_FIELD,
    LATITUDE_FIELD,
    LONGITUDE_FIELD
];

export default class PropertyLocationMap
    extends LightningElement {

    @api recordId;

    isGeocoding = false;

    @wire(getRecord, {
        recordId: '$recordId',
        fields: FIELDS
    })
    propertyRecord;

    @wire(getObjectInfo, {
        objectApiName: PROPERTY_OBJECT
    })
    propertyObjectInfo;

    get propertyName() {

        return getFieldValue(
            this.propertyRecord.data,
            NAME_FIELD
        );
    }

    get latitude() {

        return getFieldValue(
            this.propertyRecord.data,
            LATITUDE_FIELD
        );
    }

    get longitude() {

        return getFieldValue(
            this.propertyRecord.data,
            LONGITUDE_FIELD
        );
    }

    get hasLocation() {

        return this.latitude != null &&
               this.longitude != null &&
               Number.isFinite(Number(this.latitude)) &&
               Number.isFinite(Number(this.longitude));
    }

    get isLoading() {

        return !this.propertyRecord.data &&
               !this.propertyRecord.error;
    }

    get canGeocode() {

        return this.propertyObjectInfo?.data
            ?.updateable === true &&
            !!this.propertyRecord.data;
    }

    get loadError() {

        const error = this.propertyRecord.error;

        return error
            ? error.body?.message ||
              'Unable to load property location.'
            : undefined;
    }

    get mapMarkers() {

        if (!this.hasLocation) {
            return [];
        }

        return [
            {
                location: {
                    Latitude: Number(this.latitude),
                    Longitude: Number(this.longitude)
                },
                title: this.propertyName,
                description: 'Geocoded property location'
            }
        ];
    }

    async handleGeocode() {

        if (this.isGeocoding) {
            return;
        }

        this.isGeocoding = true;

        try {

            await geocodeProperty({
                propertyId: this.recordId
            });

            await notifyRecordUpdateAvailable([
                {
                    recordId: this.recordId
                }
            ]);

            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message:
                    'Property location updated successfully.',
                variant: 'success'
            }));

        } catch (error) {

            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message ||
                         error.message ||
                         'Unable to geocode address.',
                variant: 'error'
            }));

        } finally {

            this.isGeocoding = false;
        }
    }
}