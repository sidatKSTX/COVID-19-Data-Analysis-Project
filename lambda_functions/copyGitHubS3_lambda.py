import json
import boto3
import requests
import logging
import os
from datetime import datetime
from botocore.exceptions import ClientError, NoCredentialsError
from urllib.parse import urlparse

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize AWS clients
s3_client = boto3.client('s3')
eventbridge_client = boto3.client('events')

# Configuration
GITHUB_API_BASE = "https://api.github.com/repos/CSSEGISandData/COVID-19"
GITHUB_RAW_BASE = "https://raw.githubusercontent.com/CSSEGISandData/COVID-19"
S3_BUCKET = os.environ.get('S3_BUCKET', 'projectpro-covid19-test-data1')
EVENT_BUS_NAME = os.environ.get('EVENT_BUS_NAME', 'default')

# COVID-19 data files to download
COVID19_FILES = [
    {
        'path': 'csse_covid_19_data/csse_covid_19_time_series/time_series_covid19_confirmed_global.csv',
        's3_key': 'covid19/confirmed/time_series_covid19_confirmed_global.csv',
        'description': 'Global confirmed cases time series'
    },
    {
        'path': 'csse_covid_19_data/csse_covid_19_time_series/time_series_covid19_deaths_global.csv',
        's3_key': 'covid19/deaths/time_series_covid19_deaths_global.csv',
        'description': 'Global deaths time series'
    },
    {
        'path': 'csse_covid_19_data/csse_covid_19_time_series/time_series_covid19_recovered_global.csv',
        's3_key': 'covid19/recovered/time_series_covid19_recovered_global.csv',
        'description': 'Global recovered cases time series'
    }
]

def download_file_from_github(file_path):
    """Download a file from GitHub raw content"""
    try:
        url = f"{GITHUB_RAW_BASE}/master/{file_path}"
        logger.info(f"Downloading from: {url}")
        
        response = requests.get(url, timeout=30)
        response.raise_for_status()
        
        return response.content
    except requests.exceptions.RequestException as e:
        logger.error(f"Failed to download {file_path}: {str(e)}")
        raise

def upload_to_s3(content, s3_key, content_type='text/csv'):
    """Upload content to S3"""
    try:
        s3_client.put_object(
            Bucket=S3_BUCKET,
            Key=s3_key,
            Body=content,
            ContentType=content_type,
            Metadata={
                'source': 'github',
                'download_time': datetime.utcnow().isoformat(),
                'file_type': 'covid19_data'
            }
        )
        logger.info(f"Successfully uploaded {s3_key} to S3")
        return True
    except ClientError as e:
        logger.error(f"Failed to upload {s3_key} to S3: {str(e)}")
        raise

def create_s3_folders():
    """Create necessary S3 folders"""
    folders = [
        'covid19/',
        'covid19/confirmed/',
        'covid19/deaths/',
        'covid19/recovered/',
        'covid19/archival/',
        'covid19/processedData/'
    ]
    
    for folder in folders:
        try:
            s3_client.put_object(
                Bucket=S3_BUCKET,
                Key=folder,
                Body='',
                ContentType='application/x-directory'
            )
            logger.info(f"Created folder: {folder}")
        except ClientError as e:
            logger.warning(f"Folder {folder} might already exist: {str(e)}")

def send_eventbridge_event(execution_id, status, details):
    """Send event to EventBridge for backward compatibility"""
    try:
        event = {
            'Source': 'arn:aws:lambda:us-east-2:127214180382:function:copyGitHubS3',
            'DetailType': 'Lambda Function Execution Status Change',
            'Detail': json.dumps({
                'status': status,
                'execution_id': execution_id,
                'timestamp': datetime.utcnow().isoformat(),
                'details': details
            })
        }
        
        eventbridge_client.put_events(Entries=[event])
        logger.info("Event sent to EventBridge successfully")
    except Exception as e:
        logger.warning(f"Failed to send EventBridge event: {str(e)}")

def lambda_handler(event, context):
    """Main Lambda handler function"""
    start_time = datetime.utcnow()
    execution_id = event.get('execution_id', 'unknown')
    
    logger.info(f"Starting COVID-19 data ingestion for execution: {execution_id}")
    logger.info(f"Event: {json.dumps(event)}")
    
    try:
        # Create S3 folder structure
        create_s3_folders()
        
        # Track download results
        successful_downloads = []
        failed_downloads = []
        total_files = len(COVID19_FILES)
        
        # Download and upload each file
        for file_info in COVID19_FILES:
            try:
                logger.info(f"Processing: {file_info['description']}")
                
                # Download from GitHub
                content = download_file_from_github(file_info['path'])
                
                # Upload to S3
                upload_to_s3(content, file_info['s3_key'])
                
                successful_downloads.append({
                    'file': file_info['path'],
                    's3_key': file_info['s3_key'],
                    'description': file_info['description'],
                    'size_bytes': len(content)
                })
                
                logger.info(f"Successfully processed: {file_info['description']}")
                
            except Exception as e:
                error_msg = f"Failed to process {file_info['description']}: {str(e)}"
                logger.error(error_msg)
                failed_downloads.append({
                    'file': file_info['path'],
                    'error': str(e),
                    'description': file_info['description']
                })
        
        # Determine overall status
        if len(failed_downloads) == 0:
            status = 'success'
            message = f"All {total_files} files processed successfully"
        elif len(successful_downloads) > 0:
            status = 'partial_success'
            message = f"{len(successful_downloads)}/{total_files} files processed successfully"
        else:
            status = 'failed'
            message = f"All {total_files} files failed to process"
        
        # Calculate execution time
        execution_time = (datetime.utcnow() - start_time).total_seconds()
        
        # Prepare response
        response = {
            'status': status,
            'message': message,
            'execution_id': execution_id,
            'execution_time_seconds': execution_time,
            'total_files': total_files,
            'successful_downloads': len(successful_downloads),
            'failed_downloads': len(failed_downloads),
            's3_location': f"s3://{S3_BUCKET}/covid19/",
            'files_processed': successful_downloads,
            'errors': failed_downloads,
            'timestamp': datetime.utcnow().isoformat()
        }
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, status, response)
        
        logger.info(f"Data ingestion completed with status: {status}")
        logger.info(f"Response: {json.dumps(response, indent=2)}")
        
        return response
        
    except Exception as e:
        error_response = {
            'status': 'failed',
            'message': f"Unexpected error: {str(e)}",
            'execution_id': execution_id,
            'execution_time_seconds': (datetime.utcnow() - start_time).total_seconds(),
            'error': str(e),
            'timestamp': datetime.utcnow().isoformat()
        }
        
        logger.error(f"Unexpected error: {str(e)}")
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, 'failed', error_response)
        
        raise Exception(f"Data ingestion failed: {str(e)}")
