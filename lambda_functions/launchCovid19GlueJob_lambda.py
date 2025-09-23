import json
import boto3
import logging
import os
from datetime import datetime
from botocore.exceptions import ClientError, WaiterError

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize AWS clients
glue_client = boto3.client('glue')
eventbridge_client = boto3.client('events')

# Configuration
GLUE_JOB_NAME = os.environ.get('GLUE_JOB_NAME', 'covid19-confirmed-test1')
EVENT_BUS_NAME = os.environ.get('EVENT_BUS_NAME', 'default')
S3_BUCKET = os.environ.get('S3_BUCKET', 'projectpro-covid19-test-data1')

def validate_glue_job_exists():
    """Check if the Glue job exists and is accessible"""
    try:
        response = glue_client.get_job(JobName=GLUE_JOB_NAME)
        job_details = response['Job']
        
        logger.info(f"Glue job found: {GLUE_JOB_NAME}")
        logger.info(f"Job status: {job_details.get('LastRun', {}).get('JobRunState', 'Never Run')}")
        
        return True, job_details
    except ClientError as e:
        if e.response['Error']['Code'] == 'EntityNotFoundException':
            logger.error(f"Glue job {GLUE_JOB_NAME} not found")
            return False, None
        else:
            logger.error(f"Error checking Glue job: {str(e)}")
            return False, None

def validate_s3_data_location(s3_location):
    """Validate that the S3 data location exists and contains expected files"""
    try:
        s3_client = boto3.client('s3')
        
        # Check if the base folder exists
        response = s3_client.list_objects_v2(
            Bucket=S3_BUCKET,
            Prefix='covid19/',
            MaxKeys=10
        )
        
        if 'Contents' not in response:
            logger.error("S3 bucket does not contain expected covid19 folder")
            return False, "S3 bucket does not contain expected covid19 folder"
        
        # Check for required subfolders
        required_folders = ['confirmed/', 'deaths/', 'recovered/']
        existing_objects = [obj['Key'] for obj in response['Contents']]
        
        missing_folders = []
        for folder in required_folders:
            if not any(f"covid19/{folder}" in obj for obj in existing_objects):
                missing_folders.append(folder)
        
        if missing_folders:
            logger.warning(f"Missing required folders: {missing_folders}")
            return False, f"Missing required folders: {missing_folders}"
        
        logger.info("S3 data location validation successful")
        return True, "S3 data location validation successful"
        
    except Exception as e:
        logger.error(f"Error validating S3 data location: {str(e)}")
        return False, f"Error validating S3 data location: {str(e)}"

def start_glue_job():
    """Start the Glue job and return the job run ID"""
    try:
        # Prepare job parameters
        job_parameters = {
            '--S3_BUCKET': S3_BUCKET,
            '--S3_INPUT_PATH': 'covid19/',
            '--S3_OUTPUT_PATH': 'covid19/processedData/',
            '--JOB_NAME': GLUE_JOB_NAME,
            '--EXECUTION_TIME': datetime.utcnow().isoformat()
        }
        
        logger.info(f"Starting Glue job: {GLUE_JOB_NAME}")
        logger.info(f"Job parameters: {json.dumps(job_parameters, indent=2)}")
        
        # Start the job (let AWS generate the JobRunId automatically)
        response = glue_client.start_job_run(
            JobName=GLUE_JOB_NAME,
            Arguments=job_parameters
        )
        
        job_run_id = response['JobRunId']
        logger.info(f"Glue job started successfully with run ID: {job_run_id}")
        
        return True, job_run_id, "Glue job started successfully"
        
    except ClientError as e:
        error_msg = f"Failed to start Glue job: {str(e)}"
        logger.error(error_msg)
        return False, None, error_msg

def wait_for_job_start(job_run_id, max_wait_time=300):
    """Wait for the job to start running"""
    try:
        logger.info(f"Waiting for job {job_run_id} to start...")
        
        waiter = glue_client.get_waiter('job_running')
        waiter.wait(
            JobName=GLUE_JOB_NAME,
            JobRunId=job_run_id,
            WaiterConfig={'Delay': 10, 'MaxAttempts': max_wait_time // 10}
        )
        
        logger.info(f"Job {job_run_id} is now running")
        return True, "Job is running"
        
    except WaiterError as e:
        error_msg = f"Job {job_run_id} failed to start within {max_wait_time} seconds"
        logger.error(error_msg)
        return False, error_msg

def send_eventbridge_event(execution_id, status, details):
    """Send event to EventBridge for backward compatibility"""
    try:
        event = {
            'Source': 'arn:aws:lambda:us-east-2:127214180382:function:launchCovid19GlueJob',
            'DetailType': 'Lambda Function Execution Glue Job Status Check',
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
    s3_data_location = event.get('s3_data_location', f"s3://{S3_BUCKET}/covid19/")
    
    logger.info(f"Starting Glue job launch for execution: {execution_id}")
    logger.info(f"Event: {json.dumps(event)}")
    logger.info(f"S3 data location: {s3_data_location}")
    
    try:
        # Step 1: Validate Glue job exists
        logger.info("Step 1: Validating Glue job exists...")
        job_exists, job_details = validate_glue_job_exists()
        
        if not job_exists:
            error_msg = f"Glue job {GLUE_JOB_NAME} not found or not accessible"
            logger.error(error_msg)
            raise Exception(error_msg)
        
        # Step 2: Validate S3 data location
        logger.info("Step 2: Validating S3 data location...")
        s3_valid, s3_validation_msg = validate_s3_data_location(s3_data_location)
        
        if not s3_valid:
            logger.warning(f"S3 validation warning: {s3_validation_msg}")
            # Continue with warning instead of failing
        
        # Step 3: Start Glue job
        logger.info("Step 3: Starting Glue job...")
        job_started, job_run_id, start_message = start_glue_job()
        
        if not job_started:
            error_msg = f"Failed to start Glue job: {start_message}"
            logger.error(error_msg)
            raise Exception(error_msg)
        
        # Step 4: Wait for job to start running
        logger.info("Step 4: Waiting for job to start running...")
        job_running, running_message = wait_for_job_start(job_run_id)
        
        if not job_running:
            logger.warning(f"Job start warning: {running_message}")
            # Continue with warning instead of failing
        
        # Calculate execution time
        execution_time = (datetime.utcnow() - start_time).total_seconds()
        
        # Prepare response
        response = {
            'status': 'success',
            'message': 'Glue job launched successfully',
            'execution_id': execution_id,
            'execution_time_seconds': execution_time,
            'glue_job_name': GLUE_JOB_NAME,
            'job_run_id': job_run_id,
            's3_data_location': s3_data_location,
            's3_validation': {
                'valid': s3_valid,
                'message': s3_validation_msg
            },
            'job_start_status': {
                'started': job_started,
                'message': start_message
            },
            'job_running_status': {
                'running': job_running,
                'message': running_message
            },
            'timestamp': datetime.utcnow().isoformat()
        }
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, 'success', response)
        
        logger.info(f"Glue job launch completed successfully")
        logger.info(f"Response: {json.dumps(response, indent=2)}")
        
        return response
        
    except Exception as e:
        error_response = {
            'status': 'failed',
            'message': f"Failed to launch Glue job: {str(e)}",
            'execution_id': execution_id,
            'execution_time_seconds': (datetime.utcnow() - start_time).total_seconds(),
            'glue_job_name': GLUE_JOB_NAME,
            'error': str(e),
            'timestamp': datetime.utcnow().isoformat()
        }
        
        logger.error(f"Glue job launch failed: {str(e)}")
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, 'failed', error_response)
        
        raise Exception(f"Glue job launch failed: {str(e)}")
