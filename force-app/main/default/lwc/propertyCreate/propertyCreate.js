import { LightningElement } from 'lwc';

import { ShowToastEvent }
    from 'lightning/platformShowToastEvent';

import createProperty
    from '@salesforce/apex/PropertyCreationService.createProperty';

import geocodeProperty
    from '@salesforce/apex/PropertyGeocodingService.geocodeProperty';

const MAX_FILES = 5;

const MAX_TOTAL_SIZE = 1024 * 1024;

export default class PropertyCreate extends LightningElement {

    selectedFiles = [];

    isSaving = false;

    isReadingFiles = false;

    error;

    get isBusy() {

        return this.isSaving || this.isReadingFiles;
    }

    get hasFiles() {

        return this.selectedFiles.length > 0;
    }

    get fileCount() {

        return this.selectedFiles.length;
    }

    async handleFileChange(event) {

        if (this.isBusy) {
            return;
        }

        this.error = undefined;
        this.selectedFiles = [];

        const files = Array.from(event.target.files || []);

        if (files.length === 0) {
            return;
        }

        if (files.length > MAX_FILES) {

            this.error =
                'You can upload a maximum of 5 images.';

            return;
        }

        let totalSize = 0;

        for (const file of files) {

            if (!/\.(jpg|jpeg|png)$/i.test(file.name)) {

                this.error =
                    'Only JPG and PNG images are allowed.';

                return;
            }

            if (file.size === 0) {

                this.error =
                    'Empty image files are not allowed.';

                return;
            }

            totalSize += file.size;
        }

        if (totalSize > MAX_TOTAL_SIZE) {

            this.error =
                'Combined image size must not exceed 1 MB.';

            return;
        }

        this.isReadingFiles = true;

        try {

            this.selectedFiles = await Promise.all(

                files.map(async (file, index) => {

                    const base64Data =
                        await this.readFile(file);

                    return {

                        id: index + 1,

                        name: file.name,

                        data: base64Data
                    };
                })
            );

        } catch (error) {

            this.selectedFiles = [];

            this.error =
                'Unable to read the selected images.';

        } finally {

            this.isReadingFiles = false;
        }
    }

    readFile(file) {

        return new Promise((resolve, reject) => {

            const reader = new FileReader();

            reader.onload = () => {

                const result = reader.result;

                const base64Data =
                    result.split(',')[1];

                resolve(base64Data);
            };

            reader.onerror = () => {

                reject(
                    new Error('Image reading failed.')
                );
            };

            reader.readAsDataURL(file);
        });
    }

    async handleSubmit(event) {

        event.preventDefault();

        if (this.isBusy) {
            return;
        }

        this.error = undefined;

        if (!this.hasFiles) {

            this.error =
                'At least one property image is required.';

            return;
        }

        this.isSaving = true;

        const fields = event.detail.fields;

        const propertyData = {

            Name: fields.Name,

            Address__c: fields.Address__c,

            City__c: fields.City__c,

            State__c: fields.State__c,

            Postal_Code__c: fields.Postal_Code__c,

            Country__c: fields.Country__c,

            Type__c: fields.Type__c,

            Furnishing_Status__c:
                fields.Furnishing_Status__c,

            Status__c: fields.Status__c,

            Rent__c: fields.Rent__c,

            Description__c: fields.Description__c
        };

        let propertyId;

        try {

            propertyId = await createProperty({

                propertyJson:
                    JSON.stringify(propertyData),

                fileNames:
                    this.selectedFiles.map(
                        file => file.name
                    ),

                fileData:
                    this.selectedFiles.map(
                        file => file.data
                    )
            });

            try {

                await geocodeProperty({

                    propertyId: propertyId
                });

                this.showToast(
                    'Success',
                    'Property created successfully with images and location.',
                    'success'
                );

            } catch (geocodingError) {

                this.showToast(

                    'Property Created',

                    'Property and images saved successfully. ' +
                    'Geocoding failed: ' +
                    this.getErrorMessage(geocodingError),

                    'warning',

                    'sticky'
                );
            }

            this.dispatchEvent(

                new CustomEvent('saved', {

                    detail: {

                        recordId: propertyId
                    }
                })
            );

        } catch (error) {

            this.error =
                this.getErrorMessage(error);

            this.showToast(

                'Error',

                this.error,

                'error'
            );

        } finally {

            this.isSaving = false;
        }
    }

    handleCancel() {

        if (this.isBusy) {
            return;
        }

        this.dispatchEvent(
            new CustomEvent('cancel')
        );
    }

    getErrorMessage(error) {

        return error?.body?.message ||
            error?.message ||
            'An unexpected error occurred.';
    }

    showToast(
        title,
        message,
        variant,
        mode = 'dismissible'
    ) {

        this.dispatchEvent(

            new ShowToastEvent({

                title: title,

                message: message,

                variant: variant,

                mode: mode
            })
        );
    }
}