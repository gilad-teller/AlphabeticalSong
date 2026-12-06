# REST API resources and CORS configuration.

locals {
  api_gateway_responses = {
    INTEGRATION_FAILURE            = "504"
    RESOURCE_NOT_FOUND             = "404"
    REQUEST_TOO_LARGE              = "413"
    THROTTLED                      = "429"
    UNSUPPORTED_MEDIA_TYPE         = "415"
    AUTHORIZER_CONFIGURATION_ERROR = "500"
    DEFAULT_5XX                    = null
    DEFAULT_4XX                    = null
    BAD_REQUEST_PARAMETERS         = "400"
    BAD_REQUEST_BODY               = "400"
    WAF_FILTERED                   = "403"
    EXPIRED_TOKEN                  = "403"
    ACCESS_DENIED                  = "403"
    INVALID_API_KEY                = "403"
    UNAUTHORIZED                   = "401"
    API_CONFIGURATION_ERROR        = "500"
    QUOTA_EXCEEDED                 = "429"
    INTEGRATION_TIMEOUT            = "504"
    MISSING_AUTHENTICATION_TOKEN   = "403"
    INVALID_SIGNATURE              = "403"
    AUTHORIZER_FAILURE             = "500"
  }

  cors_gateway_response_parameters = {
    "gatewayresponse.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token'"
    "gatewayresponse.header.Access-Control-Allow-Methods" = "'GET,OPTIONS'"
    "gatewayresponse.header.Access-Control-Allow-Origin"  = "'*'"
  }
}

resource "aws_api_gateway_rest_api" "app" {
  name                         = "AlphabeticalSong"
  api_key_source               = "HEADER"
  disable_execute_api_endpoint = false

  endpoint_configuration {
    types = ["REGIONAL"]
  }

}

resource "aws_api_gateway_method" "get" {
  rest_api_id      = aws_api_gateway_rest_api.app.id
  resource_id      = aws_api_gateway_rest_api.app.root_resource_id
  http_method      = "GET"
  authorization    = "NONE"
  api_key_required = false
  request_parameters = {
    "method.request.querystring.artist" = false
  }

}

resource "aws_api_gateway_method_response" "get_200" {
  rest_api_id = aws_api_gateway_rest_api.app.id
  resource_id = aws_api_gateway_rest_api.app.root_resource_id
  http_method = aws_api_gateway_method.get.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin" = false
  }
  response_models = {
    "application/json" = "Empty"
  }

}

resource "aws_api_gateway_integration" "get" {
  rest_api_id             = aws_api_gateway_rest_api.app.id
  resource_id             = aws_api_gateway_rest_api.app.root_resource_id
  http_method             = aws_api_gateway_method.get.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = "arn:aws:apigateway:${data.aws_region.current.name}:lambda:path/2015-03-31/functions/${aws_lambda_function.api.arn}/invocations"
  passthrough_behavior    = "WHEN_NO_MATCH"
  content_handling        = "CONVERT_TO_TEXT"
  timeout_milliseconds    = 29000

}

resource "aws_api_gateway_integration_response" "get_200" {
  rest_api_id = aws_api_gateway_rest_api.app.id
  resource_id = aws_api_gateway_rest_api.app.root_resource_id
  http_method = aws_api_gateway_method.get.http_method
  status_code = aws_api_gateway_method_response.get_200.status_code
  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin" = "'*'"
  }
  depends_on = [aws_api_gateway_integration.get]

}

resource "aws_api_gateway_method" "options" {
  rest_api_id      = aws_api_gateway_rest_api.app.id
  resource_id      = aws_api_gateway_rest_api.app.root_resource_id
  http_method      = "OPTIONS"
  authorization    = "NONE"
  api_key_required = false

}

resource "aws_api_gateway_method_response" "options_200" {
  rest_api_id = aws_api_gateway_rest_api.app.id
  resource_id = aws_api_gateway_rest_api.app.root_resource_id
  http_method = aws_api_gateway_method.options.http_method
  status_code = "200"
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = false
    "method.response.header.Access-Control-Allow-Methods" = false
    "method.response.header.Access-Control-Allow-Origin"  = false
  }
  response_models = {
    "application/json" = "Empty"
  }

}

resource "aws_api_gateway_integration" "options" {
  rest_api_id          = aws_api_gateway_rest_api.app.id
  resource_id          = aws_api_gateway_rest_api.app.root_resource_id
  http_method          = aws_api_gateway_method.options.http_method
  type                 = "MOCK"
  passthrough_behavior = "WHEN_NO_MATCH"
  timeout_milliseconds = 29000

}

resource "aws_api_gateway_integration_response" "options_200" {
  rest_api_id = aws_api_gateway_rest_api.app.id
  resource_id = aws_api_gateway_rest_api.app.root_resource_id
  http_method = aws_api_gateway_method.options.http_method
  status_code = aws_api_gateway_method_response.options_200.status_code
  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token'"
    "method.response.header.Access-Control-Allow-Methods" = "'GET,OPTIONS'"
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
  depends_on = [aws_api_gateway_integration.options]

}

resource "aws_api_gateway_gateway_response" "cors" {
  for_each = local.api_gateway_responses

  rest_api_id         = aws_api_gateway_rest_api.app.id
  response_type       = each.key
  status_code         = each.value
  response_parameters = local.cors_gateway_response_parameters
  response_templates = {
    "application/json" = "{\"message\":$context.error.messageString}"
  }

}

resource "aws_api_gateway_deployment" "prod" {
  rest_api_id = aws_api_gateway_rest_api.app.id

  triggers = {
    redeployment = sha1(jsonencode({
      methods = [
        aws_api_gateway_method.get,
        aws_api_gateway_method.options,
      ]
      method_responses = [
        aws_api_gateway_method_response.get_200,
        aws_api_gateway_method_response.options_200,
      ]
      integrations = [
        aws_api_gateway_integration.get,
        aws_api_gateway_integration.options,
      ]
      integration_responses = [
        aws_api_gateway_integration_response.get_200,
        aws_api_gateway_integration_response.options_200,
      ]
      gateway_responses = aws_api_gateway_gateway_response.cors
    }))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "prod" {
  rest_api_id           = aws_api_gateway_rest_api.app.id
  deployment_id         = aws_api_gateway_deployment.prod.id
  stage_name            = "prod"
  cache_cluster_enabled = false
  xray_tracing_enabled  = false

}
